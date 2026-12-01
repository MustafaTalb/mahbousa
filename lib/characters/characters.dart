// الشخصيات وجملها.

import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum Mood { neutral, happy, laugh, shocked, angry, sad }

enum Headwear { shmagh, ghutra, keffiyeh, hijab }

class Character {
  final String id;
  final String name;
  final String desc;
  final Color skin;
  final Color bg;
  final Headwear headwear;
  final Color clothes;
  final Color hair;
  final bool mustache;
  final bool beard;
  final bool glasses;
  final bool sunglasses;

  const Character({
    required this.id,
    required this.name,
    required this.desc,
    required this.skin,
    required this.bg,
    required this.headwear,
    required this.clothes,
    required this.hair,
    this.mustache = false,
    this.beard = false,
    this.glasses = false,
    this.sunglasses = false,
  });
}

const List<Character> characters = <Character>[
  Character(
    id: 'hajji',
    name: 'الحجّي أبو صالح',
    desc: 'شماغ أحمر وعقال، خبرة سنين',
    skin: Color(0xFFD9A57A),
    bg: Color(0xFF2E5E4E),
    headwear: Headwear.shmagh,
    clothes: Color(0xFFF2EFE8),
    hair: Color(0xFFE0E0E0),
    mustache: true,
    beard: true,
  ),
  Character(
    id: 'fahad',
    name: 'أبو فهد',
    desc: 'غترة بيضا ونظارة سودا، ما بيرحم',
    skin: Color(0xFFC68A5E),
    bg: Color(0xFF4A3B6B),
    headwear: Headwear.ghutra,
    clothes: Color(0xFFFFFFFF),
    hair: Color(0xFF1A1A1A),
    mustache: true,
    sunglasses: true,
  ),
  Character(
    id: 'nimer',
    name: 'نمر',
    desc: 'شب حماسي بكوفية',
    skin: Color(0xFFE0B08A),
    bg: Color(0xFF8C3B2E),
    headwear: Headwear.keffiyeh,
    clothes: Color(0xFF263238),
    hair: Color(0xFF2B1B12),
    beard: true,
  ),
  Character(
    id: 'umabed',
    name: 'أم العبد',
    desc: 'ستّ الكل، ما بتنغلب',
    skin: Color(0xFFE3B48F),
    bg: Color(0xFF7A5C2E),
    headwear: Headwear.hijab,
    clothes: Color(0xFF3E2A4F),
    hair: Color(0xFF000000),
    glasses: true,
  ),
];

Character characterById(String id) =>
    characters.firstWhere((c) => c.id == id, orElse: () => characters.first);

class VoiceLine {
  final String id;
  final String text;

  const VoiceLine(this.id, this.text);
}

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
