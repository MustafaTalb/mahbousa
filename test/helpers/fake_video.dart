// فيديو وهمي للاختبارات: ما في مشغّل حقيقي، والاختبار بيقرر إمتى "يخلص".

import 'package:flutter/widgets.dart';
import 'package:mahbousa/data/services/video_engine.dart';

class FakeVideoEngine implements VideoEngine {
  final List<String> opened = <String>[];
  FakeVideoClip? last;

  @override
  VideoClip open(String asset) {
    opened.add(asset);
    return last = FakeVideoClip();
  }
}

class FakeVideoClip extends VideoClip {
  bool _ready = false;
  bool _ended = false;
  bool disposed = false;

  @override
  bool get ready => _ready;
  @override
  bool get ended => _ended;
  @override
  double get aspectRatio => 16 / 9;

  @override
  Future<void> start() async {
    _ready = true;
    notifyListeners();
  }

  bool paused = false;

  @override
  void setPaused(bool value) => paused = value;

  /// الفيلم خلص.
  void finish() {
    _ended = true;
    notifyListeners();
  }

  @override
  Widget view() => const ColoredBox(key: Key('fake_video'), color: Color(0xFF000000));

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}
