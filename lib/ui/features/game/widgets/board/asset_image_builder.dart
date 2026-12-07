// صورة من الأصول كـ ui.Image للرسامين: بتنحمّل مرة، وقبل ما تجهز بيوصل null.

import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

class AssetImageBuilder extends StatefulWidget {
  const AssetImageBuilder({super.key, required this.asset, required this.builder});

  final String asset;
  final Widget Function(BuildContext context, ui.Image? image) builder;

  @override
  State<AssetImageBuilder> createState() => _AssetImageBuilderState();
}

class _AssetImageBuilderState extends State<AssetImageBuilder> {
  ui.Image? _image;
  ImageStream? _stream;
  ImageStreamListener? _listener;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stream != null) return;
    var sync = true;
    final stream = AssetImage(widget.asset).resolve(createLocalImageConfiguration(context));
    final listener = ImageStreamListener((info, _) {
      if (!mounted) return;
      // صورة جاهزة بالذاكرة بتوصل فورًا: بلا setState لتطلع بأول إطار.
      if (sync) {
        _image = info.image;
      } else {
        setState(() => _image = info.image);
      }
    }, onError: (_, __) {});
    stream.addListener(listener);
    sync = false;
    _stream = stream;
    _listener = listener;
  }

  @override
  void dispose() {
    final l = _listener;
    if (l != null) _stream?.removeListener(l);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _image);
}
