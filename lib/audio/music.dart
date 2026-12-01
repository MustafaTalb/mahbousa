// موسيقى الخلفية.

import 'package:audioplayers/audioplayers.dart';

import 'package:mahbousa/settings/app_settings.dart';

class Music {
  Music._();

  static AudioPlayer? _player;
  static bool _loaded = false;
  static bool _appPaused = false;
  static bool _inGame = false;

  /// الموسيقى بالقوائم بس، وبتوقف جوّا الدق.
  static void setInGame(bool v) {
    _inGame = v;
    apply();
  }

  static AudioPlayer get _p => _player ??= AudioPlayer();

  /// بتشغّل أو بتوقف الموسيقى حسب الإعدادات.
  static Future<void> apply() async {
    try {
      await _p.setVolume(AppSettings.musicVolume);
      if (!AppSettings.musicOn || _appPaused || _inGame) {
        await _p.pause();
        return;
      }
      if (!_loaded) {
        _loaded = true;
        await _p.setReleaseMode(ReleaseMode.loop);
        await _p.play(AssetSource('music/bg.ogg'));
      } else {
        await _p.resume();
      }
    } catch (_) {}
  }

  static Future<void> setVolume(double v) async {
    try {
      await _p.setVolume(v);
    } catch (_) {}
  }

  static void onAppPaused() {
    _appPaused = true;
    apply();
  }

  static void onAppResumed() {
    _appPaused = false;
    apply();
  }
}
