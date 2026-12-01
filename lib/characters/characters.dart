// جمل الشخصيات (مؤقتًا هون لحد ما تنتقل لطبقة البيانات).

import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import 'package:mahbousa/domain/models/voice_line.dart';

export 'package:mahbousa/domain/models/character.dart';
export 'package:mahbousa/domain/models/voice_line.dart';

/// الجمل من assets/data/lines.json (نفس الملف اللي بتتولّد منه الأصوات).
class CharacterLines {
  CharacterLines._();

  static final Map<String, Map<String, List<VoiceLine>>> _lines =
      <String, Map<String, List<VoiceLine>>>{};
  static final Random _rng = Random();

  static Future<void> load() async {
    try {
      final raw = await rootBundle.loadString('assets/data/lines.json');
      final data = jsonDecode(raw) as Map<String, dynamic>;
      for (final item in data['lines'] as List<dynamic>) {
        final m = item as Map<String, dynamic>;
        final c = m['character'] as String;
        final e = m['event'] as String;
        _lines
            .putIfAbsent(c, () => <String, List<VoiceLine>>{})
            .putIfAbsent(e, () => <VoiceLine>[])
            .add(VoiceLine(m['id'] as String, m['text'] as String));
      }
    } catch (_) {}
  }

  static VoiceLine? pick(String character, String event) {
    final list = _lines[character]?[event];
    if (list == null || list.isEmpty) return null;
    return list[_rng.nextInt(list.length)];
  }
}
