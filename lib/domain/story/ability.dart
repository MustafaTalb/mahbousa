// قدرات الشخصيات بوضع القصة (عدد محدود بكل دق).

import 'dart:math';

enum Ability { patience, calculation, daring, luck }

Ability abilityOf(String heroId) => switch (heroId) {
      'hajji' => Ability.patience,
      'fahad' => Ability.calculation,
      'nimer' => Ability.daring,
      _ => Ability.luck,
    };

/// كم مرة بالدق.
int baseUses(Ability a) => a == Ability.calculation ? 2 : 1;

String abilityName(Ability a) => switch (a) {
      Ability.patience => 'الصبر',
      Ability.calculation => 'الحساب',
      Ability.daring => 'الجرأة',
      Ability.luck => 'الحظ',
    };

String abilityDesc(Ability a) => switch (a) {
      Ability.patience => 'بعد ما ترمي وقبل ما تنقل: بتعيد رمية الزهرين.',
      Ability.calculation => 'بعد ما ترمي وقبل ما تنقل: زيد أو نقّص 1 على زهر واحد.',
      Ability.daring => 'قبل ما ترمي: بتختار رقم زهر واحد، والتاني بيطلع عشوائي.',
      Ability.luck => 'قبل ما ترمي: الرمية بتطلع جوز أكيد (الرقم عالحظ)، يعني بتلعب 4 نقلات.',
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
