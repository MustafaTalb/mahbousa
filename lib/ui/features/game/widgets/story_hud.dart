// عناصر وضع القصة فوق الطاولة: زر القدرة وساعة أبو الوقت.

import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/domain/story/ability.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/features/game/widgets/board/fire_overlay.dart';
import 'package:mahbousa/ui/features/game/widgets/game_colors.dart';

IconData abilityIcon(Ability a) => switch (a) {
      Ability.patience => Icons.hourglass_bottom,
      Ability.calculation => Icons.exposure,
      Ability.daring => Icons.casino,
      Ability.luck => Icons.auto_awesome,
    };

/// زر قدرة البطل: شريط شحن (0..1) فيه اسم القدرة. بينبض ويتوهّج بس لما تقدر تستعملها هلق
/// (متلًا الحظ قبل الرمي بس): إذا مليانة وما بتنفع هلق بيضل ذهبي هادي.
class AbilityButton extends StatefulWidget {
  const AbilityButton(
      {super.key,
      required this.ability,
      required this.charge,
      required this.enabled,
      required this.onTap,
      this.candleLit,
      this.candleSeq = 0});

  final Ability ability;

  /// الشحنة من 0 لـ 1.
  final double charge;
  final bool enabled;
  final VoidCallback onTap;

  /// شمعة البركة (شيخ الشموع): null = ما في؛ true مولعة؛ false مطفية.
  final bool? candleLit;

  /// بيزيد كل ما الشمعة تاكل من الشحنة (أو ترجع تولع).
  final int candleSeq;

  @override
  State<AbilityButton> createState() => _AbilityButtonState();
}

class _AbilityButtonState extends State<AbilityButton> with TickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  /// الشمعة أكلت من الشحنة: الشريط بيحمرّ شوي.
  late final AnimationController _bite =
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
    if (widget.candleSeq != old.candleSeq && widget.candleLit == true) _bite.forward(from: 0);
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
    _bite.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const ready = Color(0xFFFFD54F);
    const ring = Color(0xFF80DEEA);
    const off = Color(0xFF4A3A30);
    final full = _full;
    final live = _live;
    final charge = widget.charge.clamp(0.0, 1.0);
    final pct = (charge * 100).round();
    final lang = context.lang;
    final name = abilityName(widget.ability, lang);
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: full ? lang.t('$name، جاهزة', '$name, ready') : '$name, $pct%',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled
            ? () {
                context.read<AudioRepository>().play(Sound.click);
                widget.onTap();
              }
            : null,
        child: Center(
          child: AnimatedBuilder(
            animation: Listenable.merge(<Listenable>[_pulse, _bite]),
            builder: (context, _) {
              final t = Curves.easeInOut.transform(_pulse.value);
              final bite = _bite.isAnimating ? sin(_bite.value * pi) : 0.0;
              final edge = live
                  ? ready.withValues(alpha: 0.7 + 0.3 * t)
                  : full
                      ? ready.withValues(alpha: 0.45)
                      : off;
              final fg = live
                  ? ready
                  : full
                      ? ready.withValues(alpha: 0.6)
                      : const Color(0xFFB8A898);
              final radius = BorderRadius.circular(20);
              return Container(
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xE6120707),
                  borderRadius: radius,
                  border: Border.all(color: edge, width: live ? 2 : 1.5),
                  boxShadow: live
                      ? [
                          BoxShadow(
                              color: ready.withValues(alpha: 0.2 + 0.3 * t), blurRadius: 6 + 6 * t)
                        ]
                      : null,
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: Stack(
                    children: [
                      // الشحنة: تعبئة من البداية (بتتحرك بنعومة لما تزيد أو تنأكل)
                      Positioned.fill(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: charge),
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOut,
                          builder: (context, w, _) => FractionallySizedBox(
                            alignment: AlignmentDirectional.centerStart,
                            widthFactor: w,
                            child: ColoredBox(
                                color: Color.lerp(
                                    (full ? ready : ring).withValues(alpha: full ? 0.16 : 0.22),
                                    const Color(0x99FF5A1A),
                                    bite)!),
                          ),
                        ),
                      ),
                      if (widget.candleLit != null)
                        PositionedDirectional(
                          end: 6,
                          top: 0,
                          bottom: 0,
                          width: 14,
                          child: _MeterCandle(lit: widget.candleLit!, flare: bite),
                        ),
                      Center(
                        child: Padding(
                          padding: EdgeInsetsDirectional.only(
                              start: Sp.s, end: widget.candleLit == null ? Sp.s : Sp.s + 16),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(abilityIcon(widget.ability), size: 20, color: fg),
                              const SizedBox(width: Sp.s),
                              Flexible(
                                child: Text(
                                  full ? name : '$name $pct%',
                                  maxLines: 1,
                                  overflow: TextOverflow.fade,
                                  softWrap: false,
                                  style: TextStyle(
                                      color: fg, fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// شمعة البركة الصغيرة عطرف زر القدرة: لهب بيرجف (وبيكبر لما تاكل)، أو فتيلة مطفية عم تدخّن.
class _MeterCandle extends StatefulWidget {
  const _MeterCandle({required this.lit, required this.flare});

  final bool lit;
  final double flare;

  @override
  State<_MeterCandle> createState() => _MeterCandleState();
}

class _MeterCandleState extends State<_MeterCandle> with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _time = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker((e) => _time.value = e.inMicroseconds / 1e6);

  /// لما تنطفي: نفخة دخان بتخف.
  double _puffAt = -10;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void didUpdateWidget(_MeterCandle old) {
    super.didUpdateWidget(old);
    if (old.lit && !widget.lit) _puffAt = _time.value;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _time,
      builder: (context, _) {
        final now = _time.value;
        final puff = (1 - (now - _puffAt) / 2.5).clamp(0.0, 1.0);
        return CustomPaint(
          painter: _MeterCandlePainter(time: now, lit: widget.lit, flare: widget.flare, puff: puff),
        );
      },
    );
  }
}

class _MeterCandlePainter extends CustomPainter {
  _MeterCandlePainter(
      {required this.time, required this.lit, required this.flare, required this.puff});

  final double time;
  final bool lit;
  final double flare;
  final double puff;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * 0.5;
    final h = size.height * 0.42;
    final base = Offset(size.width / 2, size.height * 0.9);
    paintCandle(canvas, base, w, h,
        time: time, flame: lit ? 1.0 + 0.8 * flare : 0, seed: 2.3, smoke: lit ? 0 : 0.5 + puff);
  }

  @override
  bool shouldRepaint(_MeterCandlePainter old) => true;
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
      backgroundColor: const Color(0xF20E0506),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Sp.m),
        side: const BorderSide(color: Color(0xFF80DEEA)),
      ),
      title: Text(title, style: const TextStyle(color: GameColors.cream, fontSize: 18)),
      content: Wrap(
        spacing: Sp.s,
        runSpacing: Sp.s,
        children: [
          for (final o in options)
            SizedBox(
              height: Sp.touch,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00838F), foregroundColor: Colors.white),
                onPressed: () => Navigator.of(context).pop(o),
                child: Text(label(o),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.lang.t('لا', 'No'), style: const TextStyle(color: GameColors.muted)),
        ),
      ],
    );
  }
}
