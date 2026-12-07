// الإنجازات: شو هي، وشو لازم تعمل لتاخدها.

import 'package:mahbousa/domain/i18n/lang.dart';

enum Achievement {
  enteredHouse(Txt('دخلت البيت', 'Into the House'),
      Txt('اربح أول فصل بالقصة.', 'Win the first chapter of the story.')),
  halfHouse(Txt('نص البيت', 'Halfway Through'),
      Txt('اربح أول أربع فصول بالقصة.', 'Win the first four chapters of the story.')),
  leftHouse(
      Txt('طلعت من البيت', 'Out of the House'), Txt('خلّص القصة للآخر.', 'Finish the story.')),
  sheikh(
      Txt('شيخ الطاولة', 'Master of the Board'),
      Txt('اربح كل فصول القصة على مستوى شيخ الطاولة.',
          'Win every chapter of the story on Master of the Board.')),
  allStars(Txt('كل النجوم', 'All the Stars'),
      Txt('خد 3 نجوم بكل فصل من القصة.', 'Get 3 stars in every chapter of the story.')),
  khashab(Txt('خشب!', 'Khashab!'), Txt('اربح دق بالخشب.', 'Win a game by khashab.')),
  mars(Txt('مارس', 'Mars'), Txt('اربح دق بمارس.', 'Win a game by mars.')),
  carpenter(Txt('نجّار', 'Carpenter'), Txt('اربح 5 دقّات بالخشب.', 'Win 5 games by khashab.')),
  jailer(Txt('السجّان', 'The Jailer'),
      Txt('احبس 3 حجار لخصمك بنفس الوقت.', "Pin 3 of your opponent's checkers at the same time.")),
  free(
      Txt('حر طليق', 'Free as a Bird'),
      Txt('اربح دق بلا ما ينحبس ولا حجر إلك.',
          'Win a game without a single checker of yours pinned.')),
  comeback(
      Txt('رجعة', 'Comeback'),
      Txt('اربح شوط كنت فيه ورا بنقطتين أو أكتر.',
          'Win a match after being 2 or more points behind.')),
  robot(Txt('فكّيت براغيه', 'Unscrewed'), Txt('اغلب روبو بشوط.', 'Beat Robo in a match.')),
  ghoula(
      Txt('لقمة صعبة', 'A Tough Bite'),
      Txt('اغلب الغولة بلا ما تاكل ولا حجر إلك.',
          'Beat the Ghoula without her eating any of your checkers.'),
      villain: 'ghoula'),
  clock(
      Txt('أسرع من الوقت', 'Faster than Time'),
      Txt('اغلب أبو الوقت بلا ما يخلص وقتك ولا مرة.',
          'Beat the Timekeeper without ever running out of time.'),
      villain: 'abulwaqt'),
  friends(Txt('قعدة رفقات', 'Game Night'),
      Txt('خلّص شوط لاعبين على نفس التلفون.', 'Finish a two-player match on the same phone.'));

  const Achievement(this.title, this.desc, {this.villain});

  final Txt title;
  final Txt desc;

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
