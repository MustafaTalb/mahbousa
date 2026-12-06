// الإنجازات: شو هي، وشو لازم تعمل لتاخدها.

enum Achievement {
  enteredHouse('دخلت البيت', 'اربح أول فصل بالقصة.'),
  halfHouse('نص البيت', 'اربح أول أربع فصول بالقصة.'),
  leftHouse('طلعت من البيت', 'خلّص القصة للآخر.'),
  sheikh('شيخ الطاولة', 'اربح كل فصول القصة على مستوى شيخ الطاولة.'),
  allStars('كل النجوم', 'خد 3 نجوم بكل فصل من القصة.'),
  khashab('خشب!', 'اربح دق بالخشب.'),
  mars('مارس', 'اربح دق بمارس.'),
  carpenter('نجّار', 'اربح 5 دقّات بالخشب.'),
  jailer('السجّان', 'احبس 3 حجار لخصمك بنفس الوقت.'),
  free('حر طليق', 'اربح دق بلا ما ينحبس ولا حجر إلك.'),
  comeback('رجعة', 'اربح شوط كنت فيه ورا بنقطتين أو أكتر.'),
  robot('فكّيت براغيه', 'اغلب روبو بشوط.'),
  ghoula('لقمة صعبة', 'اغلب الغولة بلا ما تاكل ولا حجر إلك.', villain: 'ghoula'),
  clock('أسرع من الوقت', 'اغلب أبو الوقت بلا ما يخلص وقتك ولا مرة.', villain: 'abulwaqt'),
  friends('قعدة رفقات', 'خلّص شوط لاعبين على نفس التلفون.');

  const Achievement(this.title, this.desc, {this.villain});

  final String title;
  final String desc;

  /// إنجاز عن ساكن معيّن: وصفه مخفي لحد ما تغلبه (ما منحرق القصة).
  final String? villain;
}

/// إنجازات القصة من نجوم الفصول (بالترتيب) وإذا كلها انربحت على الصعب.
Set<Achievement> storyAchievements(List<int> stars, {required bool allHard}) {
  final out = <Achievement>{};
  if (stars.isNotEmpty && stars.first > 0) out.add(Achievement.enteredHouse);
  if (stars.length >= 4 && stars.take(4).every((s) => s > 0)) out.add(Achievement.halfHouse);
  final finished = stars.every((s) => s > 0);
  if (finished) out.add(Achievement.leftHouse);
  if (finished && allHard) out.add(Achievement.sheikh);
  if (stars.every((s) => s >= 3)) out.add(Achievement.allStars);
  return out;
}
