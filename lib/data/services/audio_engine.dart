// تشغيل الصوت (audioplayers) ورا واجهة: مؤثرات، أصوات شخصيات، وموسيقى بتلف.

import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';

abstract interface class AudioEngine {
  /// بيحضّر مشغّلات المؤثرات ([effectAssets] مسارات نسبية لـ assets/).
  Future<void> init(List<String> effectAssets);

  void playEffect(String asset, double volume);

  /// بيشغّل جملة، والـ Future بيخلص لما تخلص الجملة (أو إذا فشلت).
  Future<void> playVoice(String asset, double volume);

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
  Future<void> playVoice(String asset, double volume) async {}
  @override
  Future<void> setMusic(String asset, {required bool playing, required double volume}) async {}
}

/// التشغيل الحقيقي. كل الأخطاء بتنبلع: الصوت ما لازم يوقّع اللعبة.
class AudioPlayersEngine implements AudioEngine {
  final Map<String, List<AudioPlayer>> _pools = <String, List<AudioPlayer>>{};
  final Map<String, int> _next = <String, int>{};
  final List<AudioPlayer> _voices = <AudioPlayer>[];
  int _nextVoice = 0;
  // الموسيقى: مشغّلين بيتبادلوا. اللف المدموج (ReleaseMode.loop) كان يعمل قطشة عالأندرويد
  // كل ما يرجع للأول، فقبل آخر الملف بشوي بيبلّش التاني من الأول والصوت بينقل بينهم بنعومة.
  final List<AudioPlayer> _music = <AudioPlayer>[];
  int _active = 0;
  String? _musicAsset;
  Duration _musicLength = const Duration(seconds: 32);
  double _musicVolume = 1;
  bool _musicPlaying = false;
  Timer? _swapTimer;
  Timer? _fadeTimer;
  static const Duration _crossfade = Duration(milliseconds: 1200);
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
  Future<void> playVoice(String asset, double volume) async {
    if (_voices.isEmpty) return;
    final p = _voices[_nextVoice];
    _nextVoice = (_nextVoice + 1) % _voices.length;
    try {
      final done = p.onPlayerComplete.first;
      await _play(p, AssetSource(asset), volume);
      // ما بتطول جملة أكتر من هيك؛ إذا ما وصل "خلص" منكمّل.
      await done.timeout(const Duration(seconds: 7));
    } catch (_) {}
  }

  @override
  Future<void> setMusic(String asset, {required bool playing, required double volume}) async {
    try {
      _musicVolume = volume;
      while (_music.length < 2) {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        _music.add(p);
      }
      final active = _music[_active];
      if (!playing) {
        _musicPlaying = false;
        _swapTimer?.cancel();
        _endFade();
        await active.pause();
        return;
      }
      if (_musicAsset != asset) {
        _musicAsset = asset;
        _swapTimer?.cancel();
        _endFade();
        for (final p in _music) {
          await p.stop();
        }
        await active.setSource(AssetSource(asset));
        // المدة ممكن تطلع null أو 0 لحظة التحميل: بدونها كان التبديل يصير فوراً وما يوقف
        final length = await active.getDuration();
        if (length != null && length > const Duration(seconds: 5)) _musicLength = length;
        await active.setVolume(volume);
        await active.resume();
        _musicPlaying = true;
        _scheduleSwap(Duration.zero);
      } else if (!_musicPlaying) {
        await active.setVolume(volume);
        await active.resume();
        _musicPlaying = true;
        _scheduleSwap(await active.getCurrentPosition() ?? Duration.zero);
      } else if (_fadeTimer == null) {
        await active.setVolume(volume);
      }
    } catch (_) {}
  }

  /// التبديل الجاي: قبل آخر الملف بقد مدة التلاشي.
  void _scheduleSwap(Duration position) {
    _swapTimer?.cancel();
    final wait = _musicLength - _crossfade - position;
    _swapTimer = Timer(wait.isNegative ? Duration.zero : wait, () => unawaited(_swap()));
  }

  Future<void> _swap() async {
    final asset = _musicAsset;
    if (!_musicPlaying || asset == null) return;
    final from = _music[_active];
    _active = 1 - _active;
    final to = _music[_active];
    try {
      await to.stop();
      await to.play(AssetSource(asset), volume: 0);
    } catch (_) {}
    _scheduleSwap(Duration.zero);
    const steps = 24;
    var i = 0;
    _fadeTimer?.cancel();
    _fadeTimer = Timer.periodic(_crossfade ~/ steps, (t) {
      i++;
      final k = min(1.0, i / steps);
      // تلاشي بنفس القوة: الصوت ما بيضعف بالنص
      unawaited(from.setVolume(_musicVolume * cos(k * pi / 2)).catchError((_) {}));
      unawaited(to.setVolume(_musicVolume * sin(k * pi / 2)).catchError((_) {}));
      if (i >= steps) {
        t.cancel();
        _fadeTimer = null;
        unawaited(from.stop().catchError((_) {}));
      }
    });
  }

  /// بيوقف تلاشي شغّال: القديم بيسكت، والجديد بياخد الصوت كامل.
  void _endFade() {
    if (_fadeTimer == null) return;
    _fadeTimer!.cancel();
    _fadeTimer = null;
    unawaited(_music[1 - _active].stop().catchError((_) {}));
    unawaited(_music[_active].setVolume(_musicVolume).catchError((_) {}));
  }

  Future<void> _play(AudioPlayer p, Source src, double volume) async {
    try {
      await p.stop();
      await p.setVolume(volume);
      await p.play(src);
    } catch (_) {}
  }
}
