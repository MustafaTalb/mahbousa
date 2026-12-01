// المؤثرات الصوتية وأصوات الشخصيات.

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import 'package:mahbousa/settings/app_settings.dart';

enum Sound { click, dice, move, pin, khashab, bearoff, win, lose, slap }

class Sfx {
  Sfx._();

  static final Map<Sound, List<AudioPlayer>> _pools =
      <Sound, List<AudioPlayer>>{};
  static final Map<Sound, int> _next = <Sound, int>{};
  static final List<AudioPlayer> _voices = <AudioPlayer>[];
  static int _nextVoice = 0;
  static bool _started = false;

  static String _path(Sound s) => 'sounds/${s.name}.wav';

  static Future<void> init() async {
    if (_started) return;
    _started = true;
    try {
      // الأصوات ما بتوقف موسيقى الخلفية ولا موسيقى تطبيقات تانية.
      await AudioPlayer.global.setAudioContext(AudioContext(
        android: AudioContextAndroid(audioFocus: AndroidAudioFocus.none),
      ));
    } catch (_) {}
    try {
      await AudioCache.instance.loadAll(Sound.values.map(_path).toList());
    } catch (_) {}
    for (final s in Sound.values) {
      final count = (s == Sound.click || s == Sound.move) ? 3 : 2;
      final list = <AudioPlayer>[];
      for (var i = 0; i < count; i++) {
        try {
          final p = AudioPlayer();
          await p.setReleaseMode(ReleaseMode.stop);
          await p.setPlayerMode(PlayerMode.lowLatency);
          list.add(p);
        } catch (_) {}
      }
      _pools[s] = list;
      _next[s] = 0;
    }
    for (var i = 0; i < 2; i++) {
      try {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        _voices.add(p);
      } catch (_) {}
    }
  }

  static void play(Sound s) {
    if (!AppSettings.sfxOn) return;
    final list = _pools[s];
    if (list == null || list.isEmpty) return;
    final i = _next[s] ?? 0;
    _next[s] = (i + 1) % list.length;
    unawaited(_play(list[i], AssetSource(_path(s)), AppSettings.sfxVolume));
  }

  /// جملة لشخصية (ملف بـ assets/voices).
  static void voice(String clipId) {
    if (!AppSettings.voiceOn || _voices.isEmpty) return;
    final p = _voices[_nextVoice];
    _nextVoice = (_nextVoice + 1) % _voices.length;
    unawaited(_play(p, AssetSource('voices/$clipId.ogg'), AppSettings.voiceVolume));
  }

  static Future<void> _play(AudioPlayer p, Source src, double volume) async {
    try {
      await p.stop();
      await p.setVolume(volume);
      await p.play(src);
    } catch (_) {}
  }
}
