// تشغيل الصوت (audioplayers) ورا واجهة: مؤثرات، أصوات شخصيات، وموسيقى بتلف.

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

abstract interface class AudioEngine {
  /// بيحضّر مشغّلات المؤثرات ([effectAssets] مسارات نسبية لـ assets/).
  Future<void> init(List<String> effectAssets);

  void playEffect(String asset, double volume);

  void playVoice(String asset, double volume);

  /// بيشغّل [asset] بلفّ، أو بيوقفه مؤقتًا.
  Future<void> setMusic(String asset, {required bool playing, required double volume});
}

/// بدون صوت (للاختبارات).
class SilentAudioEngine implements AudioEngine {
  const SilentAudioEngine();

  @override
  Future<void> init(List<String> effectAssets) async {}
  @override
  void playEffect(String asset, double volume) {}
  @override
  void playVoice(String asset, double volume) {}
  @override
  Future<void> setMusic(String asset, {required bool playing, required double volume}) async {}
}

/// التشغيل الحقيقي. كل الأخطاء بتنبلع: الصوت ما لازم يوقّع اللعبة.
class AudioPlayersEngine implements AudioEngine {
  final Map<String, List<AudioPlayer>> _pools = <String, List<AudioPlayer>>{};
  final Map<String, int> _next = <String, int>{};
  final List<AudioPlayer> _voices = <AudioPlayer>[];
  int _nextVoice = 0;
  AudioPlayer? _music;
  String? _musicAsset;
  bool _started = false;

  /// المؤثرات اللي بتتكرر بسرعة إلها مشغّلات أكتر.
  static const Set<String> _busy = <String>{'sounds/click.wav', 'sounds/move.wav'};

  @override
  Future<void> init(List<String> effectAssets) async {
    if (_started) return;
    _started = true;
    try {
      // الأصوات ما بتوقف موسيقى الخلفية ولا موسيقى تطبيقات تانية.
      await AudioPlayer.global.setAudioContext(AudioContext(
        android: const AudioContextAndroid(audioFocus: AndroidAudioFocus.none),
      ));
    } catch (_) {}
    try {
      await AudioCache.instance.loadAll(effectAssets);
    } catch (_) {}
    for (final asset in effectAssets) {
      final list = <AudioPlayer>[];
      for (var i = 0; i < (_busy.contains(asset) ? 3 : 2); i++) {
        try {
          final p = AudioPlayer();
          await p.setReleaseMode(ReleaseMode.stop);
          await p.setPlayerMode(PlayerMode.lowLatency);
          list.add(p);
        } catch (_) {}
      }
      _pools[asset] = list;
      _next[asset] = 0;
    }
    for (var i = 0; i < 2; i++) {
      try {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        _voices.add(p);
      } catch (_) {}
    }
  }

  @override
  void playEffect(String asset, double volume) {
    final list = _pools[asset];
    if (list == null || list.isEmpty) return;
    final i = _next[asset] ?? 0;
    _next[asset] = (i + 1) % list.length;
    unawaited(_play(list[i], AssetSource(asset), volume));
  }

  @override
  void playVoice(String asset, double volume) {
    if (_voices.isEmpty) return;
    final p = _voices[_nextVoice];
    _nextVoice = (_nextVoice + 1) % _voices.length;
    unawaited(_play(p, AssetSource(asset), volume));
  }

  @override
  Future<void> setMusic(String asset, {required bool playing, required double volume}) async {
    try {
      final p = _music ??= AudioPlayer();
      await p.setVolume(volume);
      if (!playing) {
        await p.pause();
        return;
      }
      if (_musicAsset != asset) {
        _musicAsset = asset;
        await p.setReleaseMode(ReleaseMode.loop);
        await p.play(AssetSource(asset));
      } else {
        await p.resume();
      }
    } catch (_) {}
  }

  Future<void> _play(AudioPlayer p, Source src, double volume) async {
    try {
      await p.stop();
      await p.setVolume(volume);
      await p.play(src);
    } catch (_) {}
  }
}
