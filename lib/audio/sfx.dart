// المؤثرات الصوتية.

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

enum Sound { click, dice, move, pin, khashab, bearoff, win, lose }

class Sfx {
  Sfx._();

  static bool enabled = true;
  static final Map<Sound, List<AudioPlayer>> _pools = <Sound, List<AudioPlayer>>{};
  static final Map<Sound, int> _next = <Sound, int>{};
  static bool _started = false;

  static String _path(Sound s) => 'sounds/${s.name}.wav';

  static Future<void> init() async {
    if (_started) return;
    _started = true;
    try {
      await AudioCache.instance
          .loadAll(Sound.values.map(_path).toList());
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
  }

  static void play(Sound s) {
    if (!enabled) return;
    final list = _pools[s];
    if (list == null || list.isEmpty) return;
    final i = _next[s] ?? 0;
    _next[s] = (i + 1) % list.length;
    unawaited(_play(list[i], s));
  }

  static Future<void> _play(AudioPlayer p, Sound s) async {
    try {
      await p.stop();
      await p.play(AssetSource(_path(s)));
    } catch (_) {}
  }
}
