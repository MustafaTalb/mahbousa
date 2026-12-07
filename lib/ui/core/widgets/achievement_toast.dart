// شريط "إنجاز جديد": بينزل من فوق، كاس ذهبي واسم الإنجاز.

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/domain/achievements/achievement.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

class AchievementToast extends StatelessWidget {
  const AchievementToast({super.key, required this.achievement});

  /// الإنجاز اللي عم يطلع هلق (null = ما في شي).
  final Achievement? achievement;

  @override
  Widget build(BuildContext context) {
    final a = achievement;
    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, -0.6), end: Offset.zero)
                .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutBack)),
            child: child,
          ),
        ),
        child: a == null ? const SizedBox.shrink() : _Banner(key: ValueKey(a), achievement: a),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({super.key, required this.achievement});

  final Achievement achievement;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        key: const Key('achievement_toast'),
        padding: const EdgeInsets.fromLTRB(Sp.l, Sp.s, Sp.m, Sp.s),
        decoration: BoxDecoration(
          color: const Color(0xF0140B04),
          borderRadius: BorderRadius.circular(Sp.l),
          border: Border.all(color: MenuColors.gold.withValues(alpha: 0.85), width: 1.5),
          boxShadow: const [BoxShadow(color: Color(0x66FFB300), blurRadius: 18)],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events_rounded, color: MenuColors.gold, size: 30),
            const SizedBox(width: Sp.s),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.lang.t('إنجاز جديد', 'New achievement'),
                    style: MenuText.small(color: MenuColors.gold, size: 13)),
                Text(achievement.title.of(context.lang), style: MenuText.item(20)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
