// عناصر وضع القصة فوق الطاولة: زر القدرة، الرهان، وساعة أبو الوقت.

import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/ability.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/features/game/widgets/game_colors.dart';

IconData abilityIcon(Ability a) => switch (a) {
      Ability.patience => Icons.hourglass_bottom,
      Ability.calculation => Icons.exposure,
      Ability.daring => Icons.casino,
      Ability.luck => Icons.auto_awesome,
    };

/// زر قدرة البطل: حلقة شحن حواليه (0..1)، ولما بتجهز بينبض ويتوهّج لحتى تستعملها.
class AbilityButton extends StatefulWidget {
  const AbilityButton(
      {super.key,
      required this.ability,
      required this.charge,
      required this.enabled,
      required this.onTap});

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
    if (_full) {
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
    const ready = Color(0xFFFFD54F);
    const ring = Color(0xFF80DEEA);
    const off = Color(0xFF4A3A30);
    final full = _full;
    final pct = (widget.charge.clamp(0.0, 1.0) * 100).round();
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label:
          full ? '${abilityName(widget.ability)}، جاهزة' : '${abilityName(widget.ability)}، $pct%',
      child: GestureDetector(
        onTap: widget.enabled
            ? () {
                context.read<AudioRepository>().play(Sound.click);
                widget.onTap();
              }
            : null,
        child: SizedBox(
          width: Sp.touch,
          height: Sp.touch,
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (context, _) {
              final t = Curves.easeInOut.transform(_pulse.value);
              return Transform.scale(
                scale: full ? 1.0 + 0.12 * t : 1.0,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: full ? const Color(0xFF3A2A06) : const Color(0xCC0E0506),
                        boxShadow: full
                            ? [
                                BoxShadow(
                                    color: ready.withValues(alpha: 0.35 + 0.35 * t),
                                    blurRadius: 8 + 10 * t,
                                    spreadRadius: 1 + 2 * t)
                              ]
                            : null,
                      ),
                      child: Icon(abilityIcon(widget.ability),
                          size: 20, color: full ? ready : const Color(0xFF6E6055)),
                    ),
                    SizedBox(
                      width: 42,
                      height: 42,
                      child: CircularProgressIndicator(
                        value: widget.charge.clamp(0.0, 1.0),
                        strokeWidth: 3,
                        backgroundColor: off,
                        valueColor: AlwaysStoppedAnimation<Color>(full ? ready : ring),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// مكعب الرهان: قيمته، ومين معه.
class CubeBadge extends StatelessWidget {
  const CubeBadge(
      {super.key, required this.value, required this.canDouble, required this.onDouble});

  final int value;
  final bool canDouble;
  final VoidCallback onDouble;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFF1E6CF),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF8E1010), width: 2),
            boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 6)],
          ),
          child: Text('×$value',
              style: const TextStyle(
                  color: Color(0xFF8E1010), fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        if (canDouble) ...[
          const SizedBox(height: Sp.xs),
          SizedBox(
            height: Sp.touch,
            child: ElevatedButton(
              key: const Key('double_button'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8E1010), foregroundColor: Colors.white),
              onPressed: () {
                context.read<AudioRepository>().play(Sound.click);
                onDouble();
              },
              child: const Text('ضاعف', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ],
    );
  }
}

/// الساكن بيعرض مضاعفة الرهان.
class CubeOfferCard extends StatelessWidget {
  const CubeOfferCard(
      {super.key,
      required this.value,
      required this.villain,
      required this.onAccept,
      required this.onDrop});

  final int value;
  final Character villain;
  final VoidCallback onAccept;
  final VoidCallback onDrop;

  @override
  Widget build(BuildContext context) {
    Widget choice(String label, Color color, VoidCallback onTap) => Expanded(
          child: SizedBox(
            height: Sp.touch,
            child: ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white),
              onPressed: () {
                context.read<AudioRepository>().play(Sound.click);
                onTap();
              },
              child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        );
    return Container(
      constraints: const BoxConstraints(maxWidth: 380),
      padding: const EdgeInsets.all(Sp.m),
      decoration: BoxDecoration(
        color: const Color(0xF20E0506),
        borderRadius: BorderRadius.circular(Sp.m),
        border: Border.all(color: const Color(0xFFD50000), width: 1.5),
        boxShadow: const [BoxShadow(color: Color(0x66FF1744), blurRadius: 24)],
      ),
      child: Row(
        children: [
          Avatar(character: villain, mood: Mood.laugh, size: 64, circle: false),
          const SizedBox(width: Sp.m),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${villain.name} بدّه يضاعف الرهان لـ ×$value. إذا رفضت بتخسر الدق.',
                    style: const TextStyle(
                        color: GameColors.cream, fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: Sp.s),
                Row(
                  children: [
                    choice('قبلت', const Color(0xFFD50000), onAccept),
                    const SizedBox(width: Sp.s),
                    choice('رفضت', const Color(0xFF3A2A22), onDrop),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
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
      title: 'الحساب: زهرك $d1 و $d2',
      options: options,
      label: (o) => '${o.$1} و ${o.$2}',
    ),
  );
}

/// الجرأة: اختار رقم زهر واحد.
Future<int?> pickDaring(BuildContext context) {
  return showDialog<int>(
    context: context,
    builder: (context) => _ChoiceDialog<int>(
      title: 'الجرأة: شو بدك يطلع زهر؟',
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
          child: const Text('لا', style: TextStyle(color: GameColors.muted)),
        ),
      ],
    );
  }
}
