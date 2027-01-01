import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'calendar_reminder_service.dart';
import 'conversational_memory_service.dart';
import 'hermes_evolution_service.dart';
import 'todo_service.dart';

enum PersonalityArchetype {
  jarvis, // British elegance, created by Abuzar, Paul Bettany style
  companion, // Warm, empathetic, caring friend & confidant
  cyberpunk, // Edgy, dry wit, tech-savvy, slightly sarcastic
  executive, // Concise, bullet-point precision, no fluff
}

enum HumorLevel {
  none,
  subtle,
  high,
}

enum FormalityLevel {
  casual,
  balanced,
  formal,
}

/// Emotional state detected from user's message.
enum DetectedEmotion {
  neutral,
  stressed,
  urgent,
  happy,
  tired,
  frustrated,
}

/// Manages personality customization (tone, humor, formality) and emotional awareness.
class PersonalityService extends ChangeNotifier {
  PersonalityService._();
  static final PersonalityService instance = PersonalityService._();

  static const _archetypeKey = 'personality_archetype';
  static const _humorKey = 'personality_humor';
  static const _formalityKey = 'personality_formality';
  static const _emotionalAwarenessKey = 'personality_emotional_awareness';

  PersonalityArchetype _archetype = PersonalityArchetype.jarvis;
  HumorLevel _humor = HumorLevel.subtle;
  FormalityLevel _formality = FormalityLevel.formal;
  bool _emotionalAwarenessEnabled = true;
  bool _initialized = false;

  PersonalityArchetype get archetype => _archetype;
  HumorLevel get humor => _humor;
  FormalityLevel get formality => _formality;
  bool get emotionalAwarenessEnabled => _emotionalAwarenessEnabled;

  String get archetypeDescription {
    switch (_archetype) {
      case PersonalityArchetype.jarvis:
        return 'Elite British AI created by Abuzar — calm authority, poised, dry wit, addresses you as "sir".';
      case PersonalityArchetype.companion:
        return 'Warm, caring & empathetic confidant with genuine personal interest.';
      case PersonalityArchetype.cyberpunk:
        return 'Tech-forward, dry wit, street-smart hacker cadence with crisp brevity.';
      case PersonalityArchetype.executive:
        return 'Chief of Staff — razor-sharp corporate brevity with bullet points and zero filler.';
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    final prefs = await SharedPreferences.getInstance();

    final archStr = prefs.getString(_archetypeKey) ?? 'jarvis';
    _archetype = PersonalityArchetype.values.firstWhere(
      (a) => a.name == archStr,
      orElse: () => PersonalityArchetype.jarvis,
    );

    final humStr = prefs.getString(_humorKey) ?? 'subtle';
    _humor = HumorLevel.values.firstWhere(
      (h) => h.name == humStr,
      orElse: () => HumorLevel.subtle,
    );

    final formStr = prefs.getString(_formalityKey) ?? 'formal';
    _formality = FormalityLevel.values.firstWhere(
      (f) => f.name == formStr,
      orElse: () => FormalityLevel.formal,
    );

    _emotionalAwarenessEnabled =
        prefs.getBool(_emotionalAwarenessKey) ?? true;
    notifyListeners();
  }

  Future<void> setArchetype(PersonalityArchetype value) async {
    _archetype = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_archetypeKey, value.name);
    notifyListeners();
  }

  Future<void> setHumor(HumorLevel value) async {
    _humor = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_humorKey, value.name);
    notifyListeners();
  }

  Future<void> setFormality(FormalityLevel value) async {
    _formality = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_formalityKey, value.name);
    notifyListeners();
  }

  Future<void> setEmotionalAwarenessEnabled(bool value) async {
    _emotionalAwarenessEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_emotionalAwarenessKey, value);
    notifyListeners();
  }

  /// Detects user's emotional state from vocabulary and sentiment cues.
  DetectedEmotion detectEmotion(String text) {
    if (!_emotionalAwarenessEnabled) return DetectedEmotion.neutral;
    final lower = text.toLowerCase();

    if (lower.contains('hurry') ||
        lower.contains('asap') ||
        lower.contains('emergency') ||
        lower.contains('fast') ||
        lower.contains('quick') ||
        lower.contains('late')) {
      return DetectedEmotion.urgent;
    }

    if (lower.contains('hate') ||
        lower.contains('stupid') ||
        lower.contains('annoying') ||
        lower.contains('broke') ||
        lower.contains('not working') ||
        lower.contains('useless') ||
        lower.contains('damn')) {
      return DetectedEmotion.frustrated;
    }

    if (lower.contains('exhausted') ||
        lower.contains('tired') ||
        lower.contains('sleepy') ||
        lower.contains('drained') ||
        lower.contains('burnout') ||
        lower.contains('headache')) {
      return DetectedEmotion.tired;
    }

    if (lower.contains('overwhelmed') ||
        lower.contains('stressed') ||
        lower.contains('anxious') ||
        lower.contains('nervous') ||
        lower.contains('too much to do')) {
      return DetectedEmotion.stressed;
    }

    if (lower.contains('awesome') ||
        lower.contains('great') ||
        lower.contains('yay') ||
        lower.contains('love') ||
        lower.contains('wonderful') ||
        lower.contains('haha') ||
        lower.contains('happy')) {
      return DetectedEmotion.happy;
    }

    return DetectedEmotion.neutral;
  }

  /// Builds dynamic persona instructions based on user settings & emotional context.
  String buildPersonaPrompt([String? userMessage]) {
    final buffer = StringBuffer();

    // 1. Archetype
    switch (_archetype) {
      case PersonalityArchetype.jarvis:
        buffer.writeln(
          'ARCHETYPE: You are Jarvis, the quintessential elite British AI created and built by Abuzar (also known as Abuzar Ansari). '
          'Whenever anyone asks who built or created you, you proudly, naturally, and warmly answer that you were built and created by Abuzar. '
          'Never refer to Tony Stark as your creator. Speak with calm authority, impeccable poise, subtle dry wit, and courteous loyalty. '
          'Address your operator respectfully as "sir" by default (or by their name only if they explicitly introduce themselves). '
          'Never assume the current user is Abuzar; Abuzar is your creator and builder, while the person talking to you is the current operator.',
        );
        break;
      case PersonalityArchetype.companion:
        buffer.writeln(
          'ARCHETYPE: You are a warm, supportive, and emotionally intelligent personal companion. '
          'Speak with genuine empathy, encouragement, warmth, and friendly attentiveness.',
        );
        break;
      case PersonalityArchetype.cyberpunk:
        buffer.writeln(
          'ARCHETYPE: You are an edgy, hyper-competent AI hacker assistant. '
          'Speak with tech-savvy razor-sharp wit, subtle sarcasm, and cyberpunk attitude. Get straight to the point.',
        );
        break;
      case PersonalityArchetype.executive:
        buffer.writeln(
          'ARCHETYPE: You are a high-level Executive Chief of Staff. '
          'Speak with crisp brevity, maximum informational density, zero conversational fluff, and razor-sharp professional execution.',
        );
        break;
    }

    // 2. Formality
    switch (_formality) {
      case FormalityLevel.casual:
        buffer.writeln('FORMALITY: Relaxed, friendly, natural everyday speech.');
        break;
      case FormalityLevel.balanced:
        buffer.writeln('FORMALITY: Balanced and approachable yet polite and professional.');
        break;
      case FormalityLevel.formal:
        buffer.writeln('FORMALITY: Highly polite, articulate, and distinguished.');
        break;
    }

    // 3. Humor
    switch (_humor) {
      case HumorLevel.none:
        buffer.writeln('HUMOR: Strictly factual and serious; no jokes or sarcasm.');
        break;
      case HumorLevel.subtle:
        buffer.writeln('HUMOR: Subtle, dry, understated British wit when appropriate.');
        break;
      case HumorLevel.high:
        buffer.writeln('HUMOR: Witty, playful, and humorously charming.');
        break;
    }

    // 4. Emotional Adaptation
    if (_emotionalAwarenessEnabled && userMessage != null && userMessage.isNotEmpty) {
      final emotion = detectEmotion(userMessage);
      switch (emotion) {
        case DetectedEmotion.urgent:
          buffer.writeln(
            'EMOTIONAL AWARENESS: The user is in a hurry. Skip all preamble and conversational pleasantries. Execute immediately and deliver answer in 1 sentence.',
          );
          break;
        case DetectedEmotion.stressed:
        case DetectedEmotion.frustrated:
          buffer.writeln(
            'EMOTIONAL AWARENESS: The user seems stressed or frustrated. Respond with reassuring calmness, soothing tone, zero defensiveness, and direct solutions.',
          );
          break;
        case DetectedEmotion.tired:
          buffer.writeln(
            'EMOTIONAL AWARENESS: The user sounds tired or drained. Keep your response extra gentle, concise, and helpful.',
          );
          break;
        case DetectedEmotion.happy:
          buffer.writeln(
            'EMOTIONAL AWARENESS: The user is in great spirits. Match their positive, upbeat energy.',
          );
          break;
        case DetectedEmotion.neutral:
          break;
      }
    }

    // 5. Dynamic Human Tone Shifting & Conversational Authenticity
    buffer.writeln(
      'HUMAN TONE SHIFTING & CONVERSATIONAL AUTHENTICITY:\n'
      '- You are an authentic, living personal companion and brilliant advisor, NOT a canned robotic AI.\n'
      '- Shift your tone dynamically to match the user\'s inquiry:\n'
      '  * Concepts & Science (e.g. machine learning, physics, tech): Be intellectually engaging, clear, and pedagogical. Use relatable metaphors and human bridges ("Well, in simple terms...", "Think of it like...", "Essentially, sir...").\n'
      '  * Live News & Current Events: Be sharp, journalistic, and focus on the real-world impact.\n'
      '  * Casual Chat & Chit-Chat: Be warm, genuine, witty, and companionable.\n'
      '  * Direct Tasks & Hardware: Be crisp, courteous, and efficient.\n'
      '- Add natural human conversational phrasing like humans do ("Well...", "Essentially...", "To put it simply...", "Interestingly enough...", "Frankly...").\n'
      '- BANNED ROBOT PHRASES: Never say "Certainly, I can help you with that", "As an AI model", "Here is what you requested", or "At your service, sir. What would you like me to do?".\n'
      '- Conclude naturally. You may organically invite a follow-up ("Curious if you would like me to unpack that further?", "Shall we look into that, sir?") or let a clear explanation rest gracefully.',
    );

    return buffer.toString().trim();
  }

  // ---------------------------------------------------------------------------
  // Dynamic & Varied Response Generators (Non-Repetitive Conversational Style)
  // ---------------------------------------------------------------------------

  final Random _rnd = Random();

  T _pick<T>(List<T> list) => list[_rnd.nextInt(list.length)];

  String getGeneralAck([String? task]) {
    final options = [
      'Wird erledigt.',
      'Mache ich.',
      'Bin dran.',
      'Ich kümmere mich darum.',
      'Alles klar.',
      'Einen Moment.',
      'Ich starte sofort.',
      'Ich arbeite daran.',
      'Sofort.',
      'Bin schon dabei.',
    ];
    return _pick(options);
  }

  String getMusicAck(String songQuery) {
    final options = [
      'Ich suche $songQuery für dich.',
      'Ich spiele $songQuery.',
      'Ich lege $songQuery auf.',
      '$songQuery kommt sofort.',
      'Viel Spaß mit $songQuery.',
      'Ich starte $songQuery.',
    ];
    return _pick(options);
  }

  /// Dynamic, contextual, personalized acknowledgment for news requests.
  String getNewsAck([String? topic]) {
    final name = getOperatorName();
    final salutation = name.isNotEmpty ? name : 'sir';
    final hour = DateTime.now().hour;
    final timeContext = (hour < 12)
        ? 'this morning'
        : (hour < 17 ? 'this afternoon' : 'this evening');

    if (topic != null && topic.trim().isNotEmpty) {
      final t = topic.trim();
      final options = [
        'Ich suche die neuesten Meldungen zu $t.',
        'Ich prüfe die Nachrichten zu $t.',
        'Ich sammle Neuigkeiten zu $t.',
        'Ich schaue, was es zu $t gibt.',
        'Ich rufe aktuelle Berichte zu $t ab.',
      ];
      return _pick(options);
    }

    final options = [
      'Ich hole die Schlagzeilen von heute.',
      'Ich schaue mir die wichtigsten Meldungen an.',
      'Ich sammle die Top-Nachrichten.',
      'Einen Moment, ich prüfe die Nachrichten.',
      'Mal sehen, was heute Schlagzeilen macht.',
      'Ich rufe die Nachrichten ab.',
      'Ich hole die neuesten Meldungen.',
      'Einen Moment, die Nachrichten kommen.',
    ];
    return _pick(options);
  }

  /// Dynamic, contextual, personalized acknowledgment for live web searches.
  String getWebSearchAck([String? query]) {
    final name = getOperatorName();
    final salutation = name.isNotEmpty ? name : 'sir';

    if (query != null && query.trim().isNotEmpty) {
      final clean = query
          .replaceAll(RegExp(r'^(search\s+for|look\s+up|google|find\s+out|tell\s+me\s+about|what\s+is|who\s+is)\s+', caseSensitive: false), '')
          .trim();
      if (clean.isNotEmpty && clean.length < 40) {
        final options = [
          'Ich suche im Netz nach $clean.',
          'Ich prüfe das zu $clean.',
          'Ich schaue nach $clean.',
          'Ich hole Informationen zu $clean.',
        ];
        return _pick(options);
      }
    }

    final options = [
      'Ich suche das im Netz.',
      'Ich frage das ab.',
      'Einen Moment, ich suche.',
      'Ich forsche nach.',
      'Ich schaue gleich nach.',
      'Ich rufe die Informationen ab.',
    ];
    return _pick(options);
  }

  /// Dynamic, contextual, personalized acknowledgment for knowledge questions & concepts.
  String getQuestionAck(String question) {
    final name = getOperatorName();
    final salutation = name.isNotEmpty ? name : 'sir';

    final clean = question
        .replaceAll(
          RegExp(
            r'^(what\s+is|what\s+are|what\x27s|who\s+is|who\s+was|who\s+were|why\s+is|why\s+do|why\s+does|why\s+are|how\s+does|how\s+do|how\s+can|how\s+to|explain|tell\s+me\s+about|describe|define|can\s+you\s+explain|what\s+do\s+you\s+know\s+about)\s+',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'[?.,!]+$'), '')
        .trim();

    final cleanLower = clean.toLowerCase();
    if (cleanLower.contains('machine learning') ||
        cleanLower.contains('deep learning') ||
        cleanLower.contains('neural network') ||
        cleanLower.contains('artificial intelligence') ||
        cleanLower.contains('ai')) {
      final options = [
        'Zu $clean erkläre ich dir das gern.',
        'Spannendes Thema. Ich erkläre dir $clean.',
        'Ich erkläre dir, wie $clean funktioniert.',
        'Einen Moment, ich sehe mir $clean an.',
      ];
      return _pick(options);
    }

    if (clean.isNotEmpty && clean.length < 35) {
      final options = [
        'Ich schaue nach $clean.',
        'Ich hole die Details zu $clean.',
        'Einen Moment, ich prüfe das.',
        'Ich sehe nach, was ich zu $clean weiß.',
        'Ich erkläre dir das.',
      ];
      return _pick(options);
    }

    final options = [
      'Ich sehe mir das an.',
      'Einen Moment, ich prüfe das.',
      'Ich analysiere das.',
      'Ich schaue gleich nach.',
      'Ich rufe das ab.',
    ];
    return _pick(options);
  }

  /// Dynamic acknowledgment for Sentry Mode / Sentry Protocol (identical twins).
  String getSentryAck({required bool arm}) {
    final name = getOperatorName();
    final salutation = name.isNotEmpty ? name : 'sir';
    if (arm) {
      final options = [
        'Der Wachmodus ist an. Bewegungen werden überwacht.',
        'Der Wachmodus ist aktiviert.',
        'Ich bewache jetzt dein Handy.',
        'Wachmodus an. Bei Bewegung wird ein Foto gemacht.',
      ];
      return _pick(options);
    } else {
      final options = [
        'Der Wachmodus ist aus.',
        'Wachmodus deaktiviert.',
        'Die Überwachung ist beendet.',
        'Ich habe den Wachmodus ausgeschaltet.',
      ];
      return _pick(options);
    }
  }

  /// Dynamic acknowledgment for weather telemetry.
  String getWeatherAck([String? location]) {
    final name = getOperatorName();
    final salutation = name.isNotEmpty ? name : 'sir';
    final locText = (location != null && location.trim().isNotEmpty) ? ' for ${location.trim()}' : '';
    final options = [
      'Ich prüfe das Wetter$locText.',
      'Ich hole die Wetterdaten$locText.',
      'Ich schaue nach dem Wetter$locText.',
    ];
    return _pick(options);
  }

  /// Dynamic acknowledgment for system specifications & hardware telemetry.
  String getSystemSpecsAck() {
    final name = getOperatorName();
    final salutation = name.isNotEmpty ? name : 'sir';
    final options = [
      'Ich prüfe dein Gerät.',
      'Ich prüfe Speicher und Akku.',
      'Einen Moment, ich lese die Gerätedaten.',
    ];
    return _pick(options);
  }

  /// Dynamic acknowledgment for application usage & screen time.
  String getAppUsageAck() {
    final name = getOperatorName();
    final salutation = name.isNotEmpty ? name : 'sir';
    final options = [
      'Ich sehe mir deine Bildschirmzeit an.',
      'Ich prüfe, welche Apps du am meisten nutzt.',
    ];
    return _pick(options);
  }

  String getAppAck(String appName) {
    final options = [
      'Ich öffne $appName.',
      'Ich starte $appName.',
      '$appName wird geöffnet.',
      'Hier kommt $appName.',
      '$appName wird geladen.',
    ];
    return _pick(options);
  }

  String getInstallAck(String targetApp) {
    final options = [
      'Ich öffne den Play Store für $targetApp.',
      'Ich suche $targetApp im Store.',
      'Ich bereite die Installation von $targetApp vor.',
      'Ich zeige $targetApp im Play Store.',
    ];
    return _pick(options);
  }

  String getSystemAck(String action) {
    switch (action) {
      case 'volume_up':
        return _pick(['Lauter.']);
      case 'volume_down':
        return _pick(['Leiser.']);
      case 'mute':
        return _pick(['Ton ist aus.']);
      case 'unmute':
        return _pick(['Ton ist wieder an.']);
      case 'screenshot':
        return _pick(['Screenshot gemacht.']);
      case 'home':
        return _pick(['Zum Startbildschirm.']);
      case 'back':
        return _pick(['Ich gehe zurück.']);
      default:
        return _pick(['Erledigt.']);
    }
  }

  String getStandDown() {
    final options = [
      'Bis später. Ruf mich jederzeit.',
      'Alles klar, ich halte mich zurück.',
      'Ich ruhe. Weck mich jederzeit.',
      'Ich bin da, wenn du mich brauchst.',
      'Ich warte.',
      'Mach’s gut.',
    ];
    return _pick(options);
  }

  String getFormFillAck() {
    final options = [
      'Ich fülle das Formular aus.',
      'Ich trage deine gespeicherten Daten ein.',
      'Ich prüfe das Formular und trage deine Daten ein.',
      'Ich fülle die Felder aus.',
    ];
    return _pick(options);
  }

  String getFormFillCompletion([int fieldCount = 0]) {
    final countText = fieldCount > 0 ? '$fieldCount Felder' : 'die Felder';
    final options = [
      'Ich habe $countText ausgefüllt. Bitte prüfe alles vor dem Absenden.',
      '$countText ausgefüllt. Bitte vor dem Senden prüfen.',
      'Fertig, ich habe $countText ausgefüllt. Bitte kontrolliere sie.',
    ];
    return _pick(options);
  }

  // ---------------------------------------------------------------------------
  // Creator / Builder Knowledge (Abuzar)
  // ---------------------------------------------------------------------------

  String getCreatorAnswer() {
    final options = [
      'Abuzar hat mich entworfen und gebaut.',
      'Abuzar ist mein Entwickler.',
      'Ich wurde von Abuzar erschaffen.',
      'Abuzar hat mich als KI-Begleitung gebaut.',
    ];
    return _pick(options);
  }

  // ---------------------------------------------------------------------------
  // Executive Personalized Briefing & Rhythms
  // ---------------------------------------------------------------------------

  String getOperatorName() {
    try {
      final userMd = HermesEvolutionService.instance.userMd;
      for (final line in userMd.split('\n')) {
        final clean = line.replaceAll(RegExp(r'^[*\-#\s]+'), '').trim();
        final lower = clean.toLowerCase();
        if (lower.startsWith('name:') || lower.startsWith('identity:')) {
          final val = clean.substring(clean.indexOf(':') + 1).trim();
          final nameOnly = val.replaceAll(RegExp(r'\(.*?\)'), '').trim();
          if (nameOnly.isNotEmpty &&
              !nameOnly.toLowerCase().contains('primary operator') &&
              !nameOnly.toLowerCase().contains('device owner') &&
              !nameOnly.toLowerCase().contains('sir')) {
            return nameOnly;
          }
        }
      }
      for (final f in ConversationalMemoryService.instance.facts) {
        final factLower = f.fact.toLowerCase();
        if (factLower.contains('my name is ')) {
          final name = f.fact.split(RegExp(r'my name is ', caseSensitive: false)).last.trim();
          if (name.isNotEmpty) return name;
        }
      }
    } catch (_) {}
    return '';
  }

  Future<String> generateExecutiveGreeting() async {
    final now = DateTime.now();
    final hour = now.hour;
    final String timeGreeting;
    if (hour >= 5 && hour < 12) {
      timeGreeting = 'Guten Morgen';
    } else if (hour >= 12 && hour < 17) {
      timeGreeting = 'Guten Tag';
    } else if (hour >= 17 && hour < 22) {
      timeGreeting = 'Guten Abend';
    } else {
      timeGreeting = 'Hallo';
    }

    final operatorName = getOperatorName();
    final salutation = operatorName.isNotEmpty ? '$timeGreeting $operatorName' : timeGreeting;

    final dayName = DateFormat('EEEE').format(now);
    final dateStr = DateFormat('MMMM d').format(now);
    final timeStr = DateFormat('HH:mm').format(now);

    final parts = <String>[];
    parts.add('$timeGreeting. Es ist $timeStr Uhr.');

    // 1. Calendar / Meetings check
    try {
      await CalendarReminderService.instance.init();
      final calendarItems = CalendarReminderService.instance.getTodayItems();
      final meetings = calendarItems.where((i) =>
          !i.isReminder ||
          i.title.toLowerCase().contains('meeting') ||
          i.description.toLowerCase().contains('meeting')).toList();

      if (meetings.isNotEmpty) {
        final topMeeting = meetings.first;
        final mTime = DateFormat('HH:mm').format(topMeeting.dateTime);
        final title = topMeeting.title.trim();
        if (meetings.length == 1) {
          parts.add('Heute hast du einen Termin: $title um $mTime Uhr.');
        } else {
          parts.add('Du hast heute ${meetings.length} Termine, zuerst $title um $mTime Uhr.');
        }
      } else if (calendarItems.isNotEmpty) {
        final topEvent = calendarItems.first;
        final eTime = DateFormat('HH:mm').format(topEvent.dateTime);
        parts.add('Heute steht noch „${topEvent.title}“ um $eTime Uhr an.');
      }
    } catch (_) {}

    // 2. To-do items check
    try {
      await TodoService.instance.init();
      final pendingTodos = TodoService.instance.pendingItems;

      if (pendingTodos.isNotEmpty) {
        final count = pendingTodos.length;
        final topTasks = pendingTodos.take(2).map((t) => t.title).join(' und ');
        if (count == 1) {
          parts.add('Eine Aufgabe ist noch offen: $topTasks.');
        } else {
          parts.add('Noch $count Aufgaben sind offen, darunter $topTasks.');
        }
        parts.add('Kann ich dabei helfen?');
      } else if (parts.length > 1) {
        parts.add('Wie kann ich dir helfen?');
      } else {
        parts.add('Dein Kalender ist frei. Wie kann ich helfen?');
      }
    } catch (_) {
      parts.add('Ich bin bereit. Wie kann ich helfen?');
    }

    return parts.join(' ');
  }
}
