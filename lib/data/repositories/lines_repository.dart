// جمل الشخصيات من assets/data/lines.json (نفس الملف اللي بتتولّد منه الأصوات).

import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import 'package:mahbousa/domain/models/voice_line.dart';

class LinesRepository {
  LinesRepository(this._bundle, {Random? random}) : _rng = random ?? Random();

  final AssetBundle _bundle;
  final Random _rng;
  final Map<String, Map<String, List<VoiceLine>>> _lines = <String, Map<String, List<VoiceLine>>>{};

  Future<void> load() async {
    try {
      final raw = await _bundle.loadString('assets/data/lines.json');
      final data = jsonDecode(raw) as Map<String, dynamic>;
      for (final item in data['lines'] as List<dynamic>) {
        final m = item as Map<String, dynamic>;
        _lines
            .putIfAbsent(m['character'] as String, () => <String, List<VoiceLine>>{})
            .putIfAbsent(m['event'] as String, () => <VoiceLine>[])
            .add(VoiceLine(m['id'] as String, m['text'] as String,
                to: m['to'] as String?, textEn: m['text_en'] as String?));
      }
    } catch (_) {
      // بدون جمل: الشخصيات بتتفاعل بالوجه بس.
    }
  }

  /// جملة عشوائية للشخصية بهالحدث، أو null. [toFemale]: عم يحكي مع بنت (ياسمين)،
  /// فالجمل اللي إلها صيغتين بتطلع بصيغة المؤنث.
  VoiceLine? pick(String character, String event, {bool toFemale = false}) {
    final all = _lines[character]?[event];
    if (all == null || all.isEmpty) return null;
    final want = toFemale ? 'f' : 'm';
    final list = all.where((l) => l.to == null || l.to == want).toList();
    if (list.isEmpty) return null;
    return list[_rng.nextInt(list.length)];
  }
}
