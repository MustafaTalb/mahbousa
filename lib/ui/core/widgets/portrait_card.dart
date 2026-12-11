// كرت شخصية بإطار نحاس متل ميداليات اللعب: الصورة فوق بتذوب بشريط عتمة تحت فيه الاسم والتفاصيل.
// بيستعمله اختيار البطل، وغرف البيت، والمباراة السريعة. المقفول ما بيبيّن لا وجه ولا اسم.

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/core/images.dart';
import 'package:mahbousa/ui/core/theme/bronze.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

/// لون شريط النص تحت الصورة.
const Color _panel = Color(0xFF070405);

class PortraitCard extends StatelessWidget {
  const PortraitCard({
    super.key,
    required this.image,
    required this.title,
    required this.onTap,
    this.imageAlign = const Alignment(0, -0.5),
    this.titleColor = MenuColors.bone,
    this.details = const <Widget>[],
    this.extra = const <Widget>[],
    this.footer,
    this.locked = false,
    this.selected,
    this.reaction,
  });

  /// مسار الصورة (asset)، أو null للمقفول.
  final String? image;
  final Alignment imageAlign;

  final String title;
  final Color titleColor;

  /// تحت الاسم: القدرة أو اللعنة ووصفها.
  final List<Widget> details;

  /// تفاصيل زيادة (متل الوصف) بتنخفى إذا الكرت قصير، لحتى تضل الصورة مبيّنة.
  final List<Widget> extra;

  /// آخر الكرت (مثلًا النجوم).
  final Widget? footer;
  final bool locked;

  /// بالشاشات اللي بتختار فيها (null = ما في اختيار): المختار بحلقة أفتح ووهج، والباقي أهدى.
  final bool? selected;

  /// وجه مؤقت (مثلًا الفرحان لما تختاره) بيذوب فوق الصورة وبيرجع.
  final String? reaction;

  /// null = ما بينكبس.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const outer = BorderRadius.all(Radius.circular(Sp.s + 2));
    const inner = BorderRadius.all(Radius.circular(Sp.s));
    final base = image == null || locked
        ? const _LockedArt()
        : Image(
            image: cardImage(image!),
            fit: BoxFit.cover,
            alignment: imageAlign,
            filterQuality: FilterQuality.medium,
            errorBuilder: (context, e, s) => const ColoredBox(color: MenuColors.card),
          );
    final art = AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: reaction == null || locked
          ? KeyedSubtree(key: const ValueKey('base'), child: base)
          : Image.asset(
              reaction!,
              key: ValueKey(reaction),
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.4),
              gaplessPlayback: true,
              errorBuilder: (context, e, s) => base,
            ),
    );
    return Semantics(
      button: onTap != null,
      enabled: onTap != null,
      label: title,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          // الحلقة النحاسية برّا
          padding: EdgeInsets.all(selected == true ? 3.5 : 2.5),
          decoration: BoxDecoration(
            borderRadius: outer,
            gradient: locked || selected == false ? null : const SweepGradient(colors: bronzeRing),
            color: locked
                ? MenuColors.cardEdge
                : selected == false
                    ? bronzeDeep
                    : null,
            boxShadow: [
              const BoxShadow(color: Color(0xCC000000), blurRadius: 14, offset: Offset(0, 6)),
              if (selected == true)
                BoxShadow(color: bronzeLight.withValues(alpha: 0.45), blurRadius: 18),
            ],
          ),
          child: ClipRRect(
            borderRadius: inner,
            child: ColoredBox(
              color: _panel,
              child: LayoutBuilder(
                  builder: (context, box) => Stack(
                        fit: StackFit.expand,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // الصورة فوق: النص ما بيغطّي الوجه أبدًا، مهما كان طول الكرت
                              Expanded(
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    art,
                                    // الصورة بتذوب بشريط النص تحت، وشوي من فوق
                                    const DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.bottomCenter,
                                          end: Alignment.topCenter,
                                          colors: [
                                            _panel,
                                            Color(0x00070405),
                                            Color(0x00070405),
                                            Color(0x66070405)
                                          ],
                                          stops: [0, 0.3, 0.85, 1],
                                        ),
                                      ),
                                    ),
                                    if (locked) const Center(child: _LockMedallion()),
                                  ],
                                ),
                              ),
                              // شريط النص
                              Padding(
                                padding: const EdgeInsets.fromLTRB(Sp.s + 4, 0, Sp.s + 4, Sp.s + 4),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(title,
                                          maxLines: 1,
                                          style: MenuText.titleStyle(26).copyWith(
                                            color: locked ? MenuColors.dim : titleColor,
                                            height: 1.2,
                                          )),
                                    ),
                                    ...details,
                                    if (box.maxHeight >= 230) ...extra,
                                    if (footer != null) ...[const SizedBox(height: Sp.xs), footer!],
                                  ],
                                ),
                              ),
                            ],
                          ),
                          // اللي مش مختار بيعتم شوي، فالمختار بيبيّن
                          if (selected == false)
                            const IgnorePointer(child: ColoredBox(color: Color(0x73000000))),
                          // خط نحاس رفيع جوّا: إطار صورة قديمة
                          IgnorePointer(
                            child: Padding(
                              padding: const EdgeInsets.all(Sp.xs + 1),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: const BorderRadius.all(Radius.circular(Sp.xs)),
                                  border: Border.all(
                                      color: bronzeLine.withValues(alpha: locked ? 0.15 : 0.4),
                                      width: 1),
                                ),
                              ),
                            ),
                          ),
                        ],
                      )),
            ),
          ),
        ),
      ),
    );
  }
}

/// سطر قدرة أو لعنة: أيقونة صغيرة بحلقة نحاس والاسم.
class CardTag extends StatelessWidget {
  const CardTag({super.key, required this.label, this.icon, this.color = MenuColors.gold});

  final String label;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Sp.xs / 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Container(
              width: 22,
              height: 22,
              padding: const EdgeInsets.all(1.5),
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, gradient: SweepGradient(colors: bronzeRing)),
              child: DecoratedBox(
                decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF120A06)),
                child: Icon(icon, size: 13, color: color),
              ),
            ),
            const SizedBox(width: Sp.xs + 2),
          ],
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MenuText.item(17, color: color)),
          ),
        ],
      ),
    );
  }
}

/// سطر وصف صغير تحت الاسم.
class CardNote extends StatelessWidget {
  const CardNote(this.text, {super.key, this.maxLines = 2});

  final String text;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Sp.xs / 2),
      child: Text(text,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: MenuText.small(color: MenuColors.ash, size: 14).copyWith(height: 1.35)),
    );
  }
}

/// المقفول: عتمة ودخان خفيف، بلا وجه.
class _LockedArt extends StatelessWidget {
  const _LockedArt();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.2),
          radius: 0.9,
          colors: [Color(0xFF1E1412), Color(0xFF070405)],
        ),
      ),
    );
  }
}

class _LockMedallion extends StatelessWidget {
  const _LockMedallion();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: Sp.xxl,
      height: Sp.xxl,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(colors: [for (final c in bronzeRing) c.withValues(alpha: 0.5)]),
      ),
      child: const DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0xFF0E0806)),
        child: Icon(Icons.lock_outline, size: 22, color: MenuColors.dim),
      ),
    );
  }
}
