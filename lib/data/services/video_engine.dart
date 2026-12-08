// تشغيل الفيديو (video_player) ورا واجهة، مشان الاختبارات تشتغل بدون مشغّل حقيقي.

import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

abstract interface class VideoEngine {
  /// بيفتح فيديو من الأصول (المسار كامل، متل assets/intro/intro_ar.mp4).
  VideoClip open(String asset);
}

/// فيديو مفتوح. بيبلّغ لما يجهز ولما يخلص (أو يفشل: الفشل بيعتبر خلص، ما بيعلّق اللاعب).
abstract class VideoClip extends ChangeNotifier {
  bool get ready;
  bool get ended;
  double get aspectRatio;

  /// بيحمّل وبيشغّل.
  Future<void> start();

  /// توقيف مؤقت (اللاعب طلع من اللعبة) ورجوع.
  void setPaused(bool paused);

  /// الصورة نفسها.
  Widget view();
}

class VideoPlayerEngine implements VideoEngine {
  const VideoPlayerEngine();

  @override
  VideoClip open(String asset) => _PlayerClip(asset);
}

class _PlayerClip extends VideoClip {
  _PlayerClip(String asset) : _c = VideoPlayerController.asset(asset) {
    _c.addListener(_tick);
  }

  final VideoPlayerController _c;
  bool _ended = false;
  bool _disposed = false;

  @override
  bool get ready => _c.value.isInitialized;
  @override
  bool get ended => _ended;
  @override
  double get aspectRatio => ready ? _c.value.aspectRatio : 16 / 9;

  @override
  Future<void> start() async {
    try {
      await _c.initialize();
      if (_disposed) return;
      await _c.play();
    } catch (_) {
      _ended = true;
    }
    _notify();
  }

  void _tick() {
    final v = _c.value;
    final atEnd = v.isInitialized &&
        v.duration > Duration.zero &&
        v.position >= v.duration - const Duration(milliseconds: 200) &&
        !v.isPlaying;
    if (!_ended && (v.hasError || atEnd)) _ended = true;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void setPaused(bool paused) {
    if (_disposed || !ready || _ended) return;
    paused ? _c.pause() : _c.play();
  }

  @override
  Widget view() => VideoPlayer(_c);

  @override
  void dispose() {
    _disposed = true;
    _c.removeListener(_tick);
    _c.dispose();
    super.dispose();
  }
}
