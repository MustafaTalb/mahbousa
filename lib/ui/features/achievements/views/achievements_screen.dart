// الإنجازات: شبكة كروت، اللي انفتح بكاس دهبي، والباقي مقفول.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/theme/bronze.dart';
import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/achievements_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/core/widgets/menu_header.dart';
import 'package:mahbousa/ui/features/achievements/view_models/achievements_view_model.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  late final AchievementsViewModel _vm = AchievementsViewModel(
      context.read<AchievementsRepository>(), context.read<StoryRepository>());

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MenuColors.bg,
      body: DecoratedBox(
        decoration: menuBackdrop,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: _vm,
            builder: (context, _) => Padding(
              padding: const EdgeInsets.fromLTRB(Sp.s, Sp.s, Sp.m, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: MenuHeader(title: context.lang.t('الإنجازات', 'Achievements'))),
                      Text(
                          context.lang
                              .t('${_vm.count} من ${_vm.total}', '${_vm.count} of ${_vm.total}'),
                          style: MenuText.item(18, color: MenuColors.gold)),
                    ],
                  ),
                  const SizedBox(height: Sp.s),
                  Expanded(
                    child: LayoutBuilder(builder: (context, c) {
                      final cols = c.maxWidth > 900 ? 3 : 2;
                      final entries = _vm.entries;
                      return GridView.builder(
                        padding: const EdgeInsets.only(bottom: Sp.m),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          mainAxisSpacing: Sp.s,
                          crossAxisSpacing: Sp.s,
                          mainAxisExtent: 88,
                        ),
                        itemCount: entries.length,
                        itemBuilder: (context, i) => _Card(entry: entries[i]),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.entry});

  final AchievementEntry entry;

  @override
  Widget build(BuildContext context) {
    final on = entry.unlocked;
    return Container(
      key: Key('ach_${entry.achievement.name}'),
      padding: const EdgeInsets.symmetric(horizontal: Sp.m, vertical: Sp.s),
      decoration: BoxDecoration(
        color: on ? const Color(0xFF1A1006) : MenuColors.card,
        borderRadius: BorderRadius.circular(Sp.s + 2),
        border: Border.all(
            color: on ? MenuColors.gold.withValues(alpha: 0.6) : bronzeDeep.withValues(alpha: 0.7),
            width: on ? 1.5 : 1),
        boxShadow: on ? const [BoxShadow(color: Color(0x33FFB300), blurRadius: 12)] : null,
      ),
      child: Row(
        children: [
          // ميدالية نحاس متل ميداليات اللعب: ذهب للمحقّق، وهادية للمقفول
          Container(
            width: Sp.xxl,
            height: Sp.xxl,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                  colors: [for (final c in bronzeRing) on ? c : c.withValues(alpha: 0.35)]),
            ),
            child: DecoratedBox(
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF0E0806)),
              child: Icon(on ? Icons.emoji_events_rounded : Icons.lock_outline_rounded,
                  color: on ? MenuColors.gold : MenuColors.dim.withValues(alpha: 0.6), size: 24),
            ),
          ),
          const SizedBox(width: Sp.m),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.achievement.title.of(context.lang),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MenuText.item(19, color: on ? MenuColors.bone : MenuColors.ash)),
                Text(entry.desc.of(context.lang),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: MenuText.small(size: 14, color: on ? MenuColors.ash : MenuColors.dim)),
              ],
            ),
          ),
          if (entry.progress != null)
            Text(entry.progress!, style: MenuText.small(color: MenuColors.gold, size: 15)),
        ],
      ),
    );
  }
}
