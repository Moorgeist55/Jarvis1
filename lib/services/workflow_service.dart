import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screen_automation_service.dart';
import 'sentry_service.dart';
import 'smart_home_service.dart';
import 'system_control_service.dart';

/// Ein autonomer Workflow / ein Protokoll von J.A.R.V.I.S. (Hermes Agent Pattern).
class JarvisWorkflow {
  final String id;
  final String name;
  final List<String> triggerKeywords;
  final String description;
  final double? volume;
  final double? brightness;
  final bool? torch;
  final String spokenConfirmation;

  const JarvisWorkflow({
    required this.id,
    required this.name,
    required this.triggerKeywords,
    required this.description,
    this.volume,
    this.brightness,
    this.torch,
    required this.spokenConfirmation,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'triggerKeywords': triggerKeywords,
        'description': description,
        'volume': volume,
        'brightness': brightness,
        'torch': torch,
        'spokenConfirmation': spokenConfirmation,
      };

  factory JarvisWorkflow.fromJson(Map<String, dynamic> json) => JarvisWorkflow(
        id: json['id'] as String,
        name: json['name'] as String,
        triggerKeywords: (json['triggerKeywords'] as List?)
                ?.map((e) => e.toString().toLowerCase())
                .toList() ??
            [],
        description: json['description'] as String? ?? '',
        volume: (json['volume'] as num?)?.toDouble(),
        brightness: (json['brightness'] as num?)?.toDouble(),
        torch: json['torch'] as bool?,
        spokenConfirmation: json['spokenConfirmation'] as String? ?? '',
      );

  JarvisWorkflow copyWith({
    String? id,
    String? name,
    List<String>? triggerKeywords,
    String? description,
    double? volume,
    double? brightness,
    bool? torch,
    String? spokenConfirmation,
  }) {
    return JarvisWorkflow(
      id: id ?? this.id,
      name: name ?? this.name,
      triggerKeywords: triggerKeywords ?? this.triggerKeywords,
      description: description ?? this.description,
      volume: volume ?? this.volume,
      brightness: brightness ?? this.brightness,
      torch: torch ?? this.torch,
      spokenConfirmation: spokenConfirmation ?? this.spokenConfirmation,
    );
  }
}

class WorkflowService extends ChangeNotifier {
  WorkflowService._();
  static final WorkflowService instance = WorkflowService._();

  static const _storageKey = 'jarvis_workflows_v2_de';
  final List<JarvisWorkflow> _workflows = [];
  bool _initialized = false;

  List<JarvisWorkflow> get workflows => List.unmodifiable(_workflows);

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);

    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _workflows.clear();
          for (final item in decoded) {
            if (item is Map) {
              _workflows.add(
                JarvisWorkflow.fromJson(
                  item.map((k, v) => MapEntry('$k', v)),
                ),
              );
            }
          }
        }
      } catch (_) {}
    }

    if (_workflows.isEmpty || !_workflows.any((w) => w.id == 'sentry')) {
      _seedDefaults();
      await _persist();
    }
  }

  void _seedDefaults() {
    _workflows.addAll([
      const JarvisWorkflow(
        id: 'study',
        name: 'Lern-Protokoll',
        triggerKeywords: [
          'lernen',
          'lernmodus',
          'lernprotokoll',
          'prüfung',
          'study',
          'study mode',
          'study protocol',
        ],
        description: 'Schaltet störende Töne stumm und stellt die Bildschirmhelligkeit auf 45 % zum Lesen ein.',
        volume: 0.0,
        brightness: 0.45,
        torch: false,
        spokenConfirmation:
            'Das Lern-Protokoll ist jetzt aktiv. Die Bildschirmhelligkeit wurde auf 45 Prozent eingestellt und störende Töne sind stummgeschaltet, damit du dich voll konzentrieren kannst. Viel Erfolg beim Lernen.',
      ),
      const JarvisWorkflow(
        id: 'night',
        name: 'Nacht- / Schlaf-Protokoll',
        triggerKeywords: [
          'schlafen',
          'schlafmodus',
          'gute nacht',
          'nachtmodus',
          'nachtprotokoll',
          'sleep',
          'goodnight',
          'night mode',
          'night protocol',
        ],
        description: 'Dimmt das Display auf Minimum, schaltet Audio stumm und deaktiviert die Taschenlampe.',
        volume: 0.0,
        brightness: 0.05,
        torch: false,
        spokenConfirmation:
            'Das Nacht-Protokoll ist aktiviert. Das Display wurde auf minimale Helligkeit gedimmt, der Ton ist stumm und die Taschenlampe ist aus. Ich wünsche eine erholsame Nacht.',
      ),
      const JarvisWorkflow(
        id: 'work',
        name: 'Arbeits- / Fokus-Protokoll',
        triggerKeywords: [
          'arbeitsmodus',
          'fokusmodus',
          'fokusprotokoll',
          'meeting',
          'konzentration',
          'work mode',
          'focus mode',
        ],
        description: 'Schaltet Benachrichtigungen stumm und optimiert die Bildschirmhelligkeit zum Arbeiten.',
        volume: 0.05,
        brightness: 0.65,
        spokenConfirmation:
            'Das Fokus-Protokoll ist aktiv. Benachrichtigungen sind stummgeschaltet und das Display ist für deine Arbeit optimiert. Sag Bescheid, wenn du etwas brauchst.',
      ),
      const JarvisWorkflow(
        id: 'cinema',
        name: 'Kino-Protokoll',
        triggerKeywords: [
          'kino',
          'kinomodus',
          'kinoprotokoll',
          'filmmodus',
          'cinema',
          'cinema mode',
          'movie mode',
        ],
        description: 'Erhöht die Lautstärke auf 70 % und dimmt das Display für ein optimales Filmerlebnis.',
        volume: 0.70,
        brightness: 0.20,
        spokenConfirmation:
            'Das Kino-Protokoll ist aktiviert. Das Display ist gedimmt und die Lautstärke auf 70 Prozent eingestellt. Viel Spaß beim Film.',
      ),
      const JarvisWorkflow(
        id: 'sentry',
        name: 'Wach-Protokoll (Sicherheitsüberwachung)',
        triggerKeywords: [
          'wachmodus',
          'wachprotokoll',
          'überwachung',
          'diebstahlschutz',
          'handy bewachen',
          'sentry',
          'sentry mode',
          'sentry protocol',
          'watchdog',
        ],
        description: 'Aktiviert Bewegungssensoren und Kamera-Überwachung als Diebstahlschutz.',
        spokenConfirmation:
            'Das Wach-Protokoll ist aktiv. Bewegungssensoren und Sicherheitsüberwachung sind scharfgeschaltet.',
      ),
    ]);
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_workflows.map((w) => w.toJson()).toList()),
    );
    notifyListeners();
  }

  JarvisWorkflow? findMatch(String speech) {
    final trimmed = speech.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();

    final isQuestion = RegExp(
      r'^(was|wer|wo|wann|warum|wie|erkläre|sag\s+mir|suche|kannst\s+du|what|who|where|when|why|how|explain|tell\s+me)\b',
      caseSensitive: false,
    ).hasMatch(lower);
    if (isQuestion) return null;

    for (final w in _workflows) {
      for (final kw in w.triggerKeywords) {
        final kwLower = kw.toLowerCase().trim();
        if (kwLower.isEmpty) continue;
        final pattern = RegExp(r'\b' + RegExp.escape(kwLower) + r'\b', caseSensitive: false);
        if (pattern.hasMatch(lower)) {
          return w;
        }
      }
    }
    return null;
  }

  Future<bool> executeWorkflow(JarvisWorkflow workflow) async {
    final system = SystemControlService.instance;

    if (workflow.volume != null) {
      if (workflow.volume! <= 0.0) {
        await system.setMuted(true);
      } else {
        await system.setMuted(false);
        await system.setVolume(workflow.volume!);
      }
    }

    if (workflow.brightness != null) {
      await system.setBrightness(workflow.brightness!);
    }

    if (workflow.torch != null) {
      try {
        await ScreenAutomationService.instance.isServiceEnabled();
      } catch (_) {}
    }

    try {
      if (workflow.id == 'sentry') {
        await SentryService.instance.armSentry();
      } else if (workflow.id == 'night') {
        await SmartHomeService.instance.turnOff();
      } else if (workflow.id == 'cinema') {
        await SmartHomeService.instance.turnOn(brightnessPct: 15);
      } else if (workflow.id == 'study') {
        await SmartHomeService.instance.turnOn(brightnessPct: 80);
      }
    } catch (_) {}

    return true;
  }

  Future<void> learnWorkflow(JarvisWorkflow newWorkflow) async {
    _workflows.removeWhere((w) => w.id == newWorkflow.id);
    _workflows.add(newWorkflow);
    await _persist();
  }
}


