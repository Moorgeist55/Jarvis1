package com.privateagent.private_agent

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import java.util.concurrent.CopyOnWriteArrayList

/**
 * Captures email and SMS notifications from Gmail, Outlook, Yahoo, and native messengers
 * so J.A.R.V.I.S. can triage and read inboxes in real-time.
 */
class InboxNotificationListenerService : NotificationListenerService() {

    companion object {
        @Volatile
        var isConnected: Boolean = false
            private set

        val capturedEmailNotifications = CopyOnWriteArrayList<Map<String, Any>>()
        val capturedSmsNotifications = CopyOnWriteArrayList<Map<String, Any>>()

        private const val MAX_SAVED = 40

        val capturedWhatsApp = CopyOnWriteArrayList<Map<String, Any>>()
        fun getRecentWhatsApp(): List<Map<String, Any>> = capturedWhatsApp.toList()

        fun getRecentEmails(): List<Map<String, Any>> = capturedEmailNotifications.toList()
        fun getRecentSms(): List<Map<String, Any>> = capturedSmsNotifications.toList()
    }

    private var tts: android.speech.tts.TextToSpeech? = null
    private var ttsReady = false
    private var lastAnnounced = ""
    private var lastCaller = ""
    private var lastCallTime = 0L

    private fun say(sentence: String) {
        val audio = getSystemService(AUDIO_SERVICE) as android.media.AudioManager
        if (audio.ringerMode != android.media.AudioManager.RINGER_MODE_NORMAL) return
        if (!ttsReady) return
        tts?.speak(sentence, android.speech.tts.TextToSpeech.QUEUE_ADD, null, "call")
    }

    private fun announce(app: String, sender: String) {
        val audio = getSystemService(AUDIO_SERVICE) as android.media.AudioManager
        if (audio.ringerMode != android.media.AudioManager.RINGER_MODE_NORMAL) return
        if (!ttsReady) return
        tts?.speak("Neue $app-Nachricht von $sender", android.speech.tts.TextToSpeech.QUEUE_ADD, null, "wa")
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        tts = android.speech.tts.TextToSpeech(applicationContext) { status ->
            if (status == android.speech.tts.TextToSpeech.SUCCESS) {
                tts?.language = java.util.Locale.GERMANY
                ttsReady = true
            }
        }
        isConnected = true
        try {
            val active = activeNotifications
            if (active != null) {
                for (sbn in active) {
                    processNotification(sbn)
                }
            }
        } catch (_: Exception) {}
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        tts?.shutdown()
        tts = null
        ttsReady = false
        isConnected = false
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        super.onNotificationPosted(sbn)
        if (sbn == null) return
        processNotification(sbn)
    }

    private fun processNotification(sbn: StatusBarNotification) {
        val pkg = sbn.packageName ?: ""
        val extras = sbn.notification?.extras ?: return

        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()
            ?: extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString() ?: ""
        val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString() ?: ""
        val postTime = sbn.postTime

        if (title.isBlank() && text.isBlank()) return

        // Eingehender Anruf (Telefon, WhatsApp, Telegram ...)
        val note = sbn.notification
        if (note.category == Notification.CATEGORY_CALL) {
            val incoming = note.fullScreenIntent != null || extras.getInt("android.callType", 0) == 1
            val now = System.currentTimeMillis()
            if (incoming && title.isNotBlank() && (title != lastCaller || now - lastCallTime > 30000)) {
                lastCaller = title
                lastCallTime = now
                say("Anruf von $title")
            }
            return
        }

        val item = mapOf(
            "package" to pkg,
            "title" to title,
            "text" to text,
            "subText" to subText,
            "timestamp" to postTime,
            "id" to sbn.id.toString()
        )

        val app = when (pkg) {
            "com.whatsapp", "com.whatsapp.w4b" -> "WhatsApp"
            "org.telegram.messenger", "org.telegram.messenger.web" -> "Telegram"
            "com.instagram.android" -> "Instagram"
            else -> null
        }
        if (app != null) {
            val flags = sbn.notification.flags
            if (flags and (Notification.FLAG_GROUP_SUMMARY or Notification.FLAG_ONGOING_EVENT) != 0) return
            val key = "$app|$title|$text"
            val known = capturedWhatsApp.any { it["app"] == app && it["title"] == title && it["text"] == text }
            capturedWhatsApp.removeIf { it["app"] == app && it["title"] == title && it["text"] == text }
            capturedWhatsApp.add(0, item + ("app" to app))
            if (capturedWhatsApp.size > MAX_SAVED) capturedWhatsApp.removeAt(capturedWhatsApp.size - 1)
            val fresh = System.currentTimeMillis() - postTime < 10000
            if (fresh && !known && key != lastAnnounced && title != app) {
                lastAnnounced = key
                announce(app, title)
            }
            return
        }

        val isEmail = pkg.contains("mail", ignoreCase = true) ||
                pkg.contains("outlook", ignoreCase = true) ||
                pkg == "com.google.android.gm" ||
                pkg == "com.microsoft.office.outlook" ||
                pkg == "com.yahoo.mobile.client.android.mail" ||
                pkg == "com.samsung.android.email.provider"

        val isSms = pkg.contains("messaging", ignoreCase = true) ||
                pkg.contains("mms", ignoreCase = true) ||
                pkg == "com.google.android.apps.messaging" ||
                pkg == "com.samsung.android.messaging"

        if (isEmail) {
            capturedEmailNotifications.removeIf { it["title"] == title && it["text"] == text }
            capturedEmailNotifications.add(0, item)
            if (capturedEmailNotifications.size > MAX_SAVED) {
                capturedEmailNotifications.removeAt(capturedEmailNotifications.size - 1)
            }
        } else if (isSms) {
            capturedSmsNotifications.removeIf { it["title"] == title && it["text"] == text }
            capturedSmsNotifications.add(0, item)
            if (capturedSmsNotifications.size > MAX_SAVED) {
                capturedSmsNotifications.removeAt(capturedSmsNotifications.size - 1)
            }
        }
    }
}

