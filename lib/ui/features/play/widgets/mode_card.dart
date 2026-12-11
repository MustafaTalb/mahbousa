// كرت مود بشاشات "العب": صورة، وتحتها العنوان والشرح. المقفول معتّم وعليه قفل وشارة.

import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/theme/bronze.dart';
import 'package:mahbousa/ui/core/widgets/controls.dart';
import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

class ModeCard extends StatelessWidget {
  const ModeCard({
    super.key,
    required this.title,
    required this.sub,
    required this.art,
    required this.onTap,
    this.titleSize = 30,
    this.glow = false,
    this.locked = false,
    this.badge,
  });

  final String title;
  final String sub;
  final Widget art;
  final VoidCallback onTap;
  final double titleSize;

  /// الكرت الرئيسي (القصة): حافة حمرا وتوهج.
  final bool glow;

  /// معتّم وعليه قفل (بس الكبسة بتشتغل، لتقول ليش مقفول).
  final bool locked;

  /// شارة صغيرة فوق (مثلًا: "قريبًا").
  final String? badge;

  @override
  Widget build(BuildContext context) {
    // نفس إطار كروت الشخصيات: حلقة نحاس برّا وخط رفيع جوّا. الكرت الرئيسي (القصة) بوهج أحمر خفيف.
    const radius = BorderRadius.all(Radius.circular(Sp.s));
    return Semantics(
      button: true,
      label: title,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.circular(Sp.s + 2)),
            gradient: locked ? null : const SweepGradient(colors: bronzeRing),
            color: locked ? MenuColors.cardEdge : null,
            boxShadow: [
              const BoxShadow(color: Color(0xCC000000), blurRadius: 14, offset: Offset(0, 6)),
              if (glow) const BoxShadow(color: Color(0x40FF1744), blurRadius: 24),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (locked)
                  ColorFiltered(
                    colorFilter: const ColorFilter.matrix(<double>[
                      0.12, 0.12, 0.12, 0, 0, //
                      0.12, 0.12, 0.12, 0, 0, //
                      0.12, 0.12, 0.12, 0, 0, //
                      0, 0, 0, 1, 0,
                    ]),
                    child: art,
                  )
                else
                  art,
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Colors.black, Color(0x99000000), Color(0x00000000)],
                      stops: [0, 0.35, 0.65],
                    ),
                  ),
                ),
                if (locked)
                  const Align(
                    alignment: Alignment(0, -0.25),
                    child: Icon(Icons.lock_outline, size: Sp.xxl, color: MenuColors.dim),
                  ),
                IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.all(Sp.xs + 1),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.all(Radius.circular(Sp.xs)),
                        border: Border.all(
                            color: bronzeLine.withValues(alpha: locked ? 0.15 : 0.4), width: 1),
                      ),
                    ),
                  ),
                ),
                if (badge != null)
                  Positioned(
                    top: Sp.s,
                    left: Sp.s,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xCC000000),
                        borderRadius: BorderRadius.circular(Sp.s),
                        border: Border.all(color: bronzeLine),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Sp.s, vertical: Sp.xs),
                        child: Text(badge!, style: MenuText.small(color: bronzeLight)),
                      ),
                    ),
                  ),
                Positioned(
                  left: Sp.m,
                  right: Sp.m,
                  bottom: Sp.s,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MenuText.item(titleSize,
                                  color: locked
                                      ? MenuColors.dim
                                      : glow
                                          ? MenuColors.ember
                                          : MenuColors.bone)
                              .copyWith(
                                  shadows: glow
                                      ? const [Shadow(color: Color(0x80FF3B2F), blurRadius: 12)]
                                      : null)),
                      Text(sub,
                          maxLines: titleSize >= 30 ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: MenuText.small(color: MenuColors.ash, size: 15)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "الشوط لـ 3 / 5 / 7".
class LengthChips extends StatelessWidget {
  const LengthChips({
    super.key,
    required this.lengths,
    required this.selected,
    required this.onSelect,
  });

  final List<int> lengths;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Sp.touch,
      child: Row(
        children: [
          Text(context.lang.t('الشوط لـ', 'Match to'),
              style: MenuText.item(20, color: MenuColors.ash)),
          const SizedBox(width: Sp.m),
          for (final n in lengths) ...[
            _LengthChip(
              key: Key('len_$n'),
              n: n,
              selected: selected == n,
              onTap: () {
                context.read<AudioRepository>().play(Sound.click);
                onSelect(n);
              },
            ),
            const SizedBox(width: Sp.s),
          ],
        ],
      ),
    );
  }
}

class _LengthChip extends StatelessWidget {
  const _LengthChip({super.key, required this.n, required this.selected, required this.onTap});

  final int n;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.lang.t('الشوط لـ $n', 'Match to $n'),
      child: SizedBox(
        width: Sp.xxl + Sp.s,
        child: ChoiceTile(label: '$n', selected: selected, onTap: onTap),
      ),
    );
  }
}

/// نافذة بستايل القوائم: عنوان، شرح، وأزرار (كل زر بيرجّع قيمته؛ الأساسي بالأحمر).
Future<T?> showMenuDialog<T>(
  BuildContext context, {
  required String title,
  String? body,
  required List<(String label, T value, bool primary)> actions,
}) {
  final audio = context.read<AudioRepository>();
  return showDialog<T>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title, style: MenuText.item(26, color: MenuColors.ember)),
      content:
          body == null ? null : Text(body, style: MenuText.small(color: MenuColors.bone, size: 17)),
      actions: [
        for (final (label, value, primary) in actions)
          MenuButton(
            label,
            key: Key('dialog_$label'),
            kind: primary ? ButtonKind.main : ButtonKind.normal,
            onPressed: () {
              audio.play(Sound.click);
              Navigator.of(context).pop(value);
            },
          ),
      ],
    ),
  );
}
