// الشخصيات وجملها.

import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/ai.dart';

enum Mood { neutral, happy, laugh, shocked, angry, sad }

enum Headwear { shmagh, ghutra, keffiyeh, hijab, none, hood }

class Character {
  final String id;
  final String name;
  final String desc;
  final Color skin;
  final Color bg;
  final Headwear headwear;
  final Color clothes;
  final Color hair;
  final Color eyes;
  final bool mustache;
  final bool beard;
  final bool glasses;
  final bool sunglasses;
  final bool old;
  final bool female;

  /// 0 = مش شيطان، 1 عفريت، 2 مارد، 3 شيطان العتمة.
  final int demon;

  const Character({
    required this.id,
    required this.name,
    required this.desc,
    required this.skin,
    required this.bg,
    required this.headwear,
    required this.clothes,
    required this.hair,
    this.eyes = const Color(0xFF5D4037),
    this.mustache = false,
    this.beard = false,
    this.glasses = false,
    this.sunglasses = false,
    this.old = false,
    this.female = false,
    this.demon = 0,
  });

  bool get isDemon => demon > 0;
}

const List<Character> characters = <Character>[
  Character(
    id: 'hajji',
    name: 'الحجّي أبو صالح',
    desc: 'شماغ أحمر وعقال، خبرة سنين',
    skin: Color(0xFFC99068),
    bg: Color(0xFF2E5E4E),
    headwear: Headwear.shmagh,
    clothes: Color(0xFFF2EFE8),
    hair: Color(0xFFE6E6E6),
    eyes: Color(0xFF4E342E),
    mustache: true,
    beard: true,
    old: true,
  ),
  Character(
    id: 'fahad',
    name: 'أبو فهد',
    desc: 'غترة بيضا ونظارة سودا، ما بيرحم',
    skin: Color(0xFFB57A52),
    bg: Color(0xFF3E3260),
    headwear: Headwear.ghutra,
    clothes: Color(0xFFFFFFFF),
    hair: Color(0xFF1A1A1A),
    mustache: true,
    beard: true,
    sunglasses: true,
  ),
  Character(
    id: 'nimer',
    name: 'نمر',
    desc: 'شب حماسي بكوفية',
    skin: Color(0xFFD7A57E),
    bg: Color(0xFF7A2E22),
    headwear: Headwear.keffiyeh,
    clothes: Color(0xFF263238),
    hair: Color(0xFF24160E),
    eyes: Color(0xFF6D4C2F),
    beard: true,
  ),
  Character(
    id: 'umabed',
    name: 'أم العبد',
    desc: 'ستّ الكل، ما بتنغلب',
    skin: Color(0xFFD9A983),
    bg: Color(0xFF6B4F26),
    headwear: Headwear.hijab,
    clothes: Color(0xFF3E2A4F),
    hair: Color(0xFF000000),
    eyes: Color(0xFF3E2723),
    glasses: true,
    old: true,
    female: true,
  ),
];

const List<Character> demons = <Character>[
  Character(
    id: 'imp',
    name: 'العفريت',
    desc: 'مشاغب وبيحب المقالب',
    skin: Color(0xFFC0512F),
    bg: Color(0xFF3A1A08),
    headwear: Headwear.none,
    clothes: Color(0xFF2B1A12),
    hair: Color(0xFF1A0A05),
    eyes: Color(0xFFFFD600),
    demon: 1,
  ),
  Character(
    id: 'marid',
    name: 'المارد',
    desc: 'أحمر وعيونه مولّعة',
    skin: Color(0xFF9E1B1B),
    bg: Color(0xFF2A0505),
    headwear: Headwear.none,
    clothes: Color(0xFF1A0D0D),
    hair: Color(0xFF0D0505),
    eyes: Color(0xFFFF6D00),
    beard: true,
    demon: 2,
  ),
  Character(
    id: 'shaitan',
    name: 'شيطان العتمة',
    desc: 'ما حدا بيهرب منه',
    skin: Color(0xFF3B0D10),
    bg: Color(0xFF0A0204),
    headwear: Headwear.hood,
    clothes: Color(0xFF0D0A0C),
    hair: Color(0xFF050203),
    eyes: Color(0xFFFF1744),
    beard: true,
    demon: 3,
  ),
];

Character demonFor(AiLevel level) => switch (level) {
      AiLevel.easy => demons[0],
      AiLevel.medium => demons[1],
      AiLevel.hard => demons[2],
    };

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
