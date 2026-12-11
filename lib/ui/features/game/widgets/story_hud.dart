// عناصر وضع القصة فوق الطاولة: زر القدرة وساعة أبو الوقت.

import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/theme/bronze.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/widgets/controls.dart';
import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/domain/story/ability.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/features/game/widgets/game_colors.dart';

IconData abilityIcon(Ability a) => switch (a) {
      Ability.patience => Icons.hourglass_bottom,
      Ability.calculation => Icons.exposure,
      Ability.daring => Icons.casino,
      Ability.luck => Icons.auto_awesome,
    };

/// زر قدرة البطل باللوحة الجانبية: [leading] (زر الإيقاف) فوق، وأيقونة القدرة بنفس الحجم تحت بآخر الشريط،
/// وجنبهن عاليمين شريط شحن (0..1) على كل الطول. بينبض ويتوهّج بس لما تقدر تستعملها هلق
/// (متلًا الحظ قبل الرمي بس): إذا مليانة وما بتنفع هلق بيضل ذهبي هادي.
/// قطر زر القدرة وزر الإيقاف (نفس الحجم).
const double abilityButtonSize = 40;

class AbilityButton extends StatefulWidget {
  const AbilityButton(
      {super.key,
      required this.ability,
      required this.charge,
      required this.enabled,
      required this.onTap,
      this.leading});

  /// زر الإيقاف: فوق الأيقونة، والشريط جنب الاتنين.
  final Widget? leading;

  final Ability ability;

  /// الشحنة من 0 لـ 1.
  final double charge;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<AbilityButton> createState() => _AbilityButtonState();
}

class _AbilityButtonState extends State<AbilityButton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  bool get _full => widget.charge >= 1;
  bool get _live => _full && widget.enabled;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant AbilityButton old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (_live) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else if (_pulse.isAnimating || _pulse.value != 0) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const ready = bronzeLight;
    const off = Color(0xFF9A7740); // نحاس، متل حلقات اللوحة
    final full = _full;
    final live = _live;
    final charge = widget.charge.clamp(0.0, 1.0);
    final pct = (charge * 100).round();
    final lang = context.lang;
    final name = abilityName(widget.ability, lang);
    void tap() {
      context.read<AudioRepository>().play(Sound.click);
      widget.onTap();
    }

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_pulse.value);
        // حافة الشريط: نحاس هادي وهو عم يتعبّى، وفاتح بينبض لما تقدر تستعملها
        final edge = live
            ? ready.withValues(alpha: 0.7 + 0.3 * t)
            : full
                ? ready.withValues(alpha: 0.6)
                : off;
        final fg = live
            ? ready
            : full
                ? ready.withValues(alpha: 0.6)
                : const Color(0xFFB8A898);
        final glow = live
            ? [BoxShadow(color: ready.withValues(alpha: 0.25 + 0.35 * t), blurRadius: 6 + 8 * t)]
            : null;
        // أيقونة القدرة: نفس زر الإيقاف بالحجم والحلقة النحاسية
        final icon = Container(
          width: abilityButtonSize,
          height: abilityButtonSize,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: SweepGradient(
                colors: live
                    ? [for (final c in bronzeRing) Color.lerp(c, ready, 0.35 + 0.35 * t)!]
                    : bronzeRing),
            boxShadow: glow ??
                const [BoxShadow(color: Color(0xAA000000), blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [Color(0xFF2A1A12), Color(0xFF0E0806)]),
            ),
            child: Icon(abilityIcon(widget.ability), size: 22, color: fg),
          ),
        );
        // الشحنة: شريط بالطول بيتعبّى من تحت
        final bar = Container(
          width: 10,
          decoration: BoxDecoration(
            color: const Color(0xE6120707),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: edge, width: 1.2),
            boxShadow: glow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: charge,
                widthFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      // بتتعبّى نار، ولما تكمل بتصير نحاس
                      colors: full
                          ? [bronzeDeep, ready]
                          : [const Color(0xFF8E2A10), const Color(0xFFFF6E40)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        Widget tappable(Widget child) => GestureDetector(
            behavior: HitTestBehavior.opaque, onTap: widget.enabled ? tap : null, child: child);
        // الشريط بياخد كل الطول اللي بتعطيه ياه اللوحة (بين الصورتين): الإيقاف بأولو والقدرة بآخرو.
        return Row(
          mainAxisSize: MainAxisSize.min,
          // الشريط عاليمين (طرف الشاشة) مهما كانت لغة النص
          textDirection: TextDirection.ltr,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // موازنة الشريط: الزرّين بيضلّوا بالنص تحت الصورة
            const SizedBox(width: 10 + Sp.xs),
            Column(
              children: [
                // الإيقاف فوق، والقدرة تحت بآخر الشريط
                if (widget.leading != null) widget.leading!,
                const Spacer(),
                Semantics(
                  button: true,
                  enabled: widget.enabled,
                  label: full ? lang.t('$name، جاهزة', '$name, ready') : '$name, $pct%',
                  child: tappable(icon),
                ),
              ],
            ),
            const SizedBox(width: Sp.xs),
            ExcludeSemantics(child: tappable(bar)),
          ],
        );
      },
    );
  }
}

/// ساعة أبو الوقت: حلقة بتفضى خلال [ms] بعد مهلة [graceMs]. بتبلّش من جديد كل ما تغيّر [seq].
class ClockRing extends StatefulWidget {
  const ClockRing(
      {super.key, required this.seq, required this.ms, required this.graceMs, this.size = 56});

  final int seq;
  final int ms;
  final int graceMs;
  final double size;

  @override
  State<ClockRing> createState() => _ClockRingState();
}

class _ClockRingState extends State<ClockRing> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);

  @override
  void initState() {
    super.initState();
    _restart();
  }

  @override
  void didUpdateWidget(ClockRing old) {
    super.didUpdateWidget(old);
    if (old.seq != widget.seq || old.ms != widget.ms) _restart();
  }

  void _restart() {
    if (widget.ms <= 0) {
      _c.stop();
      return;
    }
    _c.duration = Duration(milliseconds: widget.ms + widget.graceMs);
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ms <= 0) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final total = widget.ms + widget.graceMs;
          final elapsed = max(0.0, _c.value * total - widget.graceMs);
          final left = (1 - elapsed / widget.ms).clamp(0.0, 1.0);
          final secs = (left * widget.ms / 1000).ceil();
          return SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(
              painter: _RingPainter(left),
              child: Center(
                child: Text('$secs',
                    style: TextStyle(
                        color: left < 0.3 ? const Color(0xFFFF5252) : GameColors.cream,
                        fontWeight: FontWeight.bold,
                        fontSize: widget.size * 0.36)),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.left);

  final double left;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 3;
    canvas.drawCircle(c, r + 3, Paint()..color = const Color(0xCC0E0506));
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0x334A3A30));
    canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -pi / 2,
        2 * pi * left,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = left < 0.3 ? const Color(0xFFFF5252) : const Color(0xFFFFB74D));
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.left != left;
}

/// الحساب: اختار أي زهر بدك تغيّر.
Future<(int, int)?> pickCalculation(
    BuildContext context, int d1, int d2, List<(int, int)> options) {
  return showDialog<(int, int)>(
    context: context,
    builder: (context) => _ChoiceDialog<(int, int)>(
      title: context.langNow.t('الحساب: زهرك $d1 و $d2', 'Calculation: your dice are $d1 and $d2'),
      options: options,
      label: (o) => context.langNow.t('${o.$1} و ${o.$2}', '${o.$1} and ${o.$2}'),
    ),
  );
}

/// الجرأة: اختار رقم زهر واحد.
Future<int?> pickDaring(BuildContext context) {
  return showDialog<int>(
    context: context,
    builder: (context) => _ChoiceDialog<int>(
      title: context.langNow.t('الجرأة: شو بدك يطلع زهر؟', 'Daring: which number do you want?'),
      options: const <int>[1, 2, 3, 4, 5, 6],
      label: (o) => '$o',
    ),
  );
}

class _ChoiceDialog<T> extends StatelessWidget {
  const _ChoiceDialog({required this.title, required this.options, required this.label});

  final String title;
  final List<T> options;
  final String Function(T) label;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title, style: MenuText.item(20)),
      content: Wrap(
        spacing: Sp.s,
        runSpacing: Sp.s,
        children: [
          for (final o in options)
            SizedBox(
              height: Sp.touch,
              child: MenuButton(label(o), onPressed: () => Navigator.of(context).pop(o)),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.lang.t('لا', 'No')),
        ),
      ],
    );
  }
}
