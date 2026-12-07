// سلاسل الهاوية (شيطان العتمة): لما يحبس حجر، بتطلع سلاسل من تحت الخشب وبتلتف عالحجار اللي
// جنب الحبسة (يمين وشمال) لدور واحد. بتنفجر من شق أحمر عند طرف الخانة، بتطلع لولب حوالين الكومة
// وهي حامية، بتبرد لحديد أسود، وبالآخر بتحمى لأبيض وبتتكسر شظايا وشرار.

import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_geometry.dart';
import 'package:mahbousa/ui/features/game/widgets/board/chain_art.dart';

class AbyssChainsOverlay extends StatefulWidget {
  const AbyssChainsOverlay({super.key, required this.board, required this.gripped});

  final BoardState board;

  /// الخانات اللي حجارها مربوطة هلّق.
  final Set<int> gripped;

  @override
  State<AbyssChainsOverlay> createState() => _AbyssChainsOverlayState();
}

class _AbyssChainsOverlayState extends State<AbyssChainsOverlay> with TickerProviderStateMixin {
  /// طلوع السلاسل الجديدة وتكسير القديمة.
  late final AnimationController _t =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1700));

  /// نبض الجمر بالحلقات وهي مربوطة.
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  Set<int> _fresh = const <int>{};

  /// السلاسل اللي عم تتكسر، مع الكومة متل ما كانت (الحجار ممكن تتحرك بعدها).
  Map<int, List<Offset>> _breaking = const <int, List<Offset>>{};
  Map<int, List<Offset>> _last = const <int, List<Offset>>{};
  Size _size = Size.zero;
  ui.Image? _chain;
  ImageStream? _stream;
  ImageStreamListener? _listener;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stream != null) return;
    final stream = const AssetImage(chainTileAsset).resolve(createLocalImageConfiguration(context));
    final listener = ImageStreamListener((info, _) {
      if (mounted) setState(() => _chain = info.image);
    }, onError: (e, s) {});
    stream.addListener(listener);
    _stream = stream;
    _listener = listener;
  }

  @override
  void initState() {
    super.initState();
    _change(const <int>{});
  }

  @override
  void didUpdateWidget(AbyssChainsOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.gripped;
    if (before.length != widget.gripped.length || !before.containsAll(widget.gripped)) {
      _change(before);
    }
  }

  void _change(Set<int> before) {
    _fresh = widget.gripped.difference(before);
    _breaking = {
      for (final p in before.difference(widget.gripped))
        if (_last[p] != null) p: _last[p]!,
    };
    if (widget.gripped.isEmpty) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
    if (_fresh.isEmpty && _breaking.isEmpty) return;
    _t.forward(from: 0);
  }

  @override
  void dispose() {
    final l = _listener;
    if (l != null) _stream?.removeListener(l);
    _t.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Map<int, List<Offset>> _stacks(Size size) {
    final g = BoardGeometry(size);
    final b = widget.board;
    return {
      for (final p in widget.gripped)
        if (b.cnt[p] > 0 || b.pin[p] != none) p: g.stackPositions(p, b.cnt[p], b.pin[p] != none),
    };
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: LayoutBuilder(builder: (context, c) {
          _size = Size(c.maxWidth, c.maxHeight);
          return AnimatedBuilder(
            animation: Listenable.merge([_t, _pulse]),
            builder: (context, _) {
              final t = _t.isAnimating ? _t.value : 1.0;
              final stacks = _stacks(_size);
              _last = stacks;
              if (stacks.isEmpty && (t >= 1 || _breaking.isEmpty)) {
                return const SizedBox.expand();
              }
              return CustomPaint(
                size: Size.infinite,
                painter: AbyssChainsPainter(
                  stacks: stacks,
                  fresh: _fresh,
                  breaking: t < 1 ? _breaking : const <int, List<Offset>>{},
                  t: t,
                  pulse: _pulse.value,
                  chain: _chain,
                ),
              );
            },
          );
        }),
      ),
    );
  }
}

/// الرسم. [t] تقدّم الطلوع للخانات بـ[fresh] والتكسير للي بـ[breaking]؛ [pulse] نبض الجمر.
class AbyssChainsPainter extends CustomPainter {
  AbyssChainsPainter({
    required this.stacks,
    required this.fresh,
    required this.breaking,
    required this.t,
    required this.pulse,
    this.chain,
  });

  final Map<int, List<Offset>> stacks;
  final Set<int> fresh;
  final Map<int, List<Offset>> breaking;
  final double t;
  final double pulse;

  /// صورة الحلقة؛ إذا لسا ما جهزت بتنرسم الحلقات بالكود.
  final ui.Image? chain;

  @override
  void paint(Canvas canvas, Size size) {
    final g = BoardGeometry(size);
    final r = g.radius;
    final art = ChainArt(tile: chain, pulse: pulse);
    for (final e in stacks.entries) {
      final grow = fresh.contains(e.key) ? t : 1.0;
      art.grip(canvas, g, e.key, e.value, r, grow);
    }
    for (final e in breaking.entries) {
      art.shatter(canvas, g, e.key, e.value, r, t);
    }
  }

  @override
  bool shouldRepaint(AbyssChainsPainter old) => true;
}
