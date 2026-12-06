// قائمة الإيقاف: كمّل، سلّم الدق، عيد الشوط، الإعدادات، اطلع.

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/core/widgets/menu_item.dart';

enum PauseChoice { resume, resign, restart, settings, exit }

/// شو اختار من القائمة، ومع التسليم قديش نقطة.
typedef PauseResult = ({PauseChoice choice, int points});

class PauseMenu extends StatelessWidget {
  const PauseMenu({super.key, required this.resignLabel, required this.resignCost});

  /// نص زر التسليم، أو null إذا ما في دق عم ينلعب.
  final String? resignLabel;

  /// قديش بيكلّف التسليم (1 أو 2)، بيوصل بعد لحظة من الشبكة.
  final Future<int>? resignCost;

  @override
  Widget build(BuildContext context) {
    void close(PauseChoice c, [int points = 0]) =>
        Navigator.of(context).pop<PauseResult>((choice: c, points: points));
    return Dialog(
      backgroundColor: const Color(0xF20E0506),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Sp.m),
        side: const BorderSide(color: MenuColors.cardEdge),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: Sp.l, vertical: Sp.m),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('اللعب واقف', style: MenuText.titleStyle(30)),
              const SizedBox(height: Sp.s),
              MenuItem(
                key: const Key('pause_resume'),
                label: 'كمّل',
                size: 24,
                highlight: true,
                onTap: () => close(PauseChoice.resume),
              ),
              if (resignLabel != null && resignCost != null)
                FutureBuilder<int>(
                  future: resignCost,
                  builder: (context, snap) {
                    final pts = snap.data;
                    return MenuItem(
                      key: const Key('pause_resign'),
                      label: resignLabel!,
                      size: 24,
                      sub: switch (pts) {
                        null => '...',
                        2 => 'بنقطتين: المارس قريب',
                        _ => 'بنقطة وحدة',
                      },
                      onTap: () {
                        if (pts != null) close(PauseChoice.resign, pts);
                      },
                    );
                  },
                ),
              MenuItem(
                key: const Key('pause_restart'),
                label: 'عيد الشوط من أوله',
                sub: 'النتيجة بتتصفّر',
                size: 24,
                onTap: () => close(PauseChoice.restart),
              ),
              MenuItem(
                key: const Key('pause_settings'),
                label: 'الإعدادات',
                size: 24,
                onTap: () => close(PauseChoice.settings),
              ),
              MenuItem(
                key: const Key('pause_exit'),
                label: 'اطلع',
                sub: 'الشوط ما بينحفظ',
                size: 24,
                onTap: () => close(PauseChoice.exit),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
