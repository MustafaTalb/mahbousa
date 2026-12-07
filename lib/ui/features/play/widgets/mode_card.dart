// كرت مود بشاشات "العب": صورة، وتحتها العنوان والشرح. المقفول معتّم وعليه قفل وشارة.

import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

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
    final radius = BorderRadius.circular(Sp.m);
    return Semantics(
      button: true,
      label: title,
      child: GestureDetector(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: MenuColors.card,
            borderRadius: radius,
            border: Border.all(color: glow ? MenuColors.blood : MenuColors.cardEdge, width: 2),
            boxShadow: glow ? const [BoxShadow(color: Color(0x59FF1744), blurRadius: 24)] : null,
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
                if (badge != null)
                  Positioned(
                    top: Sp.s,
                    left: Sp.s,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xCC000000),
                        borderRadius: BorderRadius.circular(Sp.s),
                        border: Border.all(color: MenuColors.blood),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Sp.s, vertical: Sp.xs),
                        child: Text(badge!, style: MenuText.small(color: MenuColors.ember)),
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
      button: true,
      selected: selected,
      label: context.lang.t('الشوط لـ $n', 'Match to $n'),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: Sp.xxl + Sp.s,
          height: Sp.touch,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Sp.m),
            border: Border.all(color: selected ? MenuColors.ember : MenuColors.cardEdge, width: 2),
            boxShadow:
                selected ? const [BoxShadow(color: Color(0x66FF3B2F), blurRadius: 12)] : null,
          ),
          child: Text('$n',
              style: MenuText.item(22, color: selected ? MenuColors.ember : MenuColors.ash)),
        ),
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
      backgroundColor: const Color(0xFF0E0506),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Sp.m),
        side: const BorderSide(color: MenuColors.cardEdge),
      ),
      title: Text(title, style: MenuText.item(26, color: MenuColors.ember)),
      content:
          body == null ? null : Text(body, style: MenuText.small(color: MenuColors.bone, size: 17)),
      actions: [
        for (final (label, value, primary) in actions)
          TextButton(
            key: Key('dialog_$label'),
            onPressed: () {
              audio.play(Sound.click);
              Navigator.of(context).pop(value);
            },
            child: Text(label,
                style: MenuText.item(20, color: primary ? MenuColors.ember : MenuColors.dim)),
          ),
      ],
    ),
  );
}
