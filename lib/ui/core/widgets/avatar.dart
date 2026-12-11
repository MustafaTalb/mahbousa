// صور الشخصيات (مرسومة مسبقًا لكل تعبير).

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/domain/models/character.dart';

String avatarAsset(Character c, Mood mood) => 'assets/avatars/${c.id}_${mood.name}.webp';

/// صورة كرت الشخصية الطولية: سكّان البيت صورة مقدّمة الفصل (1200)، والباقي assets/cards (900x1200).
String cardAsset(Character c) =>
    villains.contains(c) ? 'assets/story/intro_${c.id}.webp' : 'assets/cards/card_${c.id}.webp';

/// بيحمّل الوجوه بالذاكرة لحتى ما ترمش. الشاشة الرئيسية بتحمّل وجوه القوائم بس (عادي وفرحان)،
/// والشوط بيحمّل كل تعابير لاعبينه لما يبلش: كل الـ 78 صورة سوا بتاكل ~90 MB من الكاش.
Future<void> precacheAvatars(BuildContext context,
    {Iterable<Character>? who, Iterable<Mood> moods = Mood.values}) async {
  for (final c in who ?? <Character>[...characters, ...computerPlayers, ...demons, ...villains]) {
    for (final m in moods) {
      if (!context.mounted) return;
      try {
        await precacheImage(AssetImage(avatarAsset(c, m)), context, onError: (e, s) {});
      } catch (_) {}
    }
  }
}

class Avatar extends StatelessWidget {
  final Character character;
  final Mood mood;
  final double size;

  /// دائرة، أو مربع بزوايا مدوّرة.
  final bool circle;
  final Color? borderColor;

  const Avatar({
    super.key,
    required this.character,
    this.mood = Mood.neutral,
    this.size = 48,
    this.circle = true,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      avatarAsset(character, mood),
      width: size,
      height: size,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      // لسا ما في صورة (سكان البيت قبل ما تنرسم صورهم): أول حرف من الاسم.
      errorBuilder: (context, error, stack) => Container(
        width: size,
        height: size,
        color: Color(character.bg),
        alignment: Alignment.center,
        child: Text(
          character.name.ar.replaceAll('ال', '').characters.first,
          style: TextStyle(
              color: Color(character.skin), fontSize: size * 0.5, fontWeight: FontWeight.bold),
        ),
      ),
    );
    final radius = BorderRadius.circular(circle ? size : size * 0.16);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: borderColor ??
              (character.isDemon ? const Color(0xCCFF3D00) : const Color(0xCCFFFFFF)),
          width: size > 60 ? 3 : 2,
        ),
        boxShadow: [
          BoxShadow(
            color: (character.isDemon ? const Color(0xFFFF1744) : Colors.black).withAlpha(110),
            blurRadius: size * 0.12,
          ),
        ],
      ),
      child: ClipRRect(borderRadius: radius, child: image),
    );
  }
}
