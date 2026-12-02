// صور الحجار الجاهزة (إذا الشكل إله صور): بتنحمّل مرة وبتنعطى للرسام.

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:mahbousa/ui/core/theme/board_theme.dart';

class CheckerSprites {
  final ui.Image light;
  final ui.Image dark;

  const CheckerSprites(this.light, this.dark);
}

/// بيبني [builder] بالصور لما يجهزوا (وقبلها null: الرسام بيرسم الحجر بالكود).
class CheckerSpritesBuilder extends StatefulWidget {
  final BoardTheme theme;
  final Widget Function(BuildContext context, CheckerSprites? sprites) builder;

  const CheckerSpritesBuilder(
      {super.key, required this.theme, required this.builder});

  @override
  State<CheckerSpritesBuilder> createState() => _CheckerSpritesBuilderState();
}

class _CheckerSpritesBuilderState extends State<CheckerSpritesBuilder> {
  CheckerSprites? _sprites;
  final List<(ImageStream, ImageStreamListener)> _streams = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_streams.isEmpty) _load();
  }

  @override
  void didUpdateWidget(CheckerSpritesBuilder old) {
    super.didUpdateWidget(old);
    if (old.theme.checkers != widget.theme.checkers) {
      _stop();
      _sprites = null;
      _load();
    }
  }

  void _load() {
    final light = widget.theme.checkerAsset(light: true);
    final dark = widget.theme.checkerAsset(light: false);
    if (light == null || dark == null) return;
    final images = <ui.Image?>[null, null];
    final config = createLocalImageConfiguration(context);
    // صور جاهزة بالذاكرة بتوصل فوراً (وقت addListener): منحطها بلا setState لتطلع بأول إطار.
    var sync = true;
    for (final (i, asset) in <(int, String)>[(0, light), (1, dark)]) {
      final stream = AssetImage(asset).resolve(config);
      final listener = ImageStreamListener((info, _) {
        images[i] = info.image;
        if (images[0] == null || images[1] == null || !mounted) return;
        final sprites = CheckerSprites(images[0]!, images[1]!);
        if (sync) {
          _sprites = sprites;
        } else {
          setState(() => _sprites = sprites);
        }
      }, onError: (_, __) {});
      stream.addListener(listener);
      _streams.add((stream, listener));
    }
    sync = false;
  }

  void _stop() {
    for (final (stream, listener) in _streams) {
      stream.removeListener(listener);
    }
    _streams.clear();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _sprites);
}
