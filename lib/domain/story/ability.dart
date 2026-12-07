// قدرات الشخصيات بوضع القصة (بتنشحن مع التقدّم).

import 'dart:math';

import 'package:mahbousa/domain/i18n/lang.dart';

enum Ability { patience, calculation, daring, luck }

Ability abilityOf(String heroId) => switch (heroId) {
      'hajji' => Ability.patience,
      'fahad' => Ability.calculation,
      'nimer' => Ability.daring,
      _ => Ability.luck,
    };

String abilityName(Ability a, Lang l) => switch (a) {
      Ability.patience => l.t('الصبر', 'Patience'),
      Ability.calculation => l.t('الحساب', 'Calculation'),
      Ability.daring => l.t('الجرأة', 'Daring'),
      Ability.luck => l.t('الحظ', 'Luck'),
    };

String abilityDesc(Ability a, Lang l) => switch (a) {
      Ability.patience => l.t('بعد ما ترمي وقبل ما تنقل: بتعيد رمية الزهرين.',
          'After you roll, before you move: roll both dice again.'),
      Ability.calculation => l.t('بعد ما ترمي وقبل ما تنقل: زيد أو نقّص 1 على زهر واحد.',
          'After you roll, before you move: add or take 1 from one die.'),
      Ability.daring => l.t('قبل ما ترمي: بتختار رقم زهر واحد، والتاني بيطلع عشوائي.',
          'Before you roll: choose one die\'s number; the other is random.'),
      Ability.luck => l.t('قبل ما ترمي: الرمية بتطلع جوز أكيد (الرقم عالحظ)، يعني بتلعب 4 نقلات.',
          'Before you roll: a sure double, so you play 4 moves.'),
    };

/// القدرة بتشتغل عالزهر بعد الرمية (لازم ما تكون نقلت ولا حجر).
bool isDiceAbility(Ability a) => a == Ability.patience || a == Ability.calculation;

/// خيارات الحساب: كل زهر +1 أو -1 (بين 1 و 6). كل خيار = الزهرين الجداد.
List<(int, int)> calculationOptions(int d1, int d2) {
  final out = <(int, int)>[];
  void add(int a, int b) {
    if (a < 1 || a > 6 || b < 1 || b > 6) return;
    if (!out.contains((a, b))) out.add((a, b));
  }

  add(d1 + 1, d2);
  add(d1 - 1, d2);
  if (d1 != d2) {
    add(d1, d2 + 1);
    add(d1, d2 - 1);
  }
  return out;
}

/// رمية بالحظ: جوز، والرقم عشوائي.
(int, int) luckRoll(Random rng) {
  final v = rng.nextInt(6) + 1;
  return (v, v);
}

/// رمية بالجرأة: [value] للزهر الأول، والتاني عشوائي.
(int, int) daringRoll(int value, Random rng) => (value, rng.nextInt(6) + 1);
