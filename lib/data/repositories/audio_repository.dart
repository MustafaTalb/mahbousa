// كل الصوت باللعبة: مؤثرات، أصوات الشخصيات، وموسيقى القوائم، حسب الإعدادات.

import 'package:mahbousa/data/services/audio_engine.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';

enum Sound { click, dice, move, pin, khashab, bearoff, win, lose, slap }

class AudioRepository {
  AudioRepository({required AudioEngine engine, required SettingsRepository settings})
      : _engine = engine,
        _settings = settings {
    _settings.addListener(_applyMusic);
  }

  final AudioEngine _engine;
  final SettingsRepository _settings;

  static const String _music = 'music/bg.ogg';
  static String _effect(Sound s) => 'sounds/${s.name}.wav';

  bool _inGame = false;
  bool _appPaused = false;

  Future<void> init() async {
    await _engine.init(Sound.values.map(_effect).toList());
    _applyMusic();
  }

  void play(Sound s) {
    final a = _settings.audio;
    if (a.sfxOn) _engine.playEffect(_effect(s), a.sfxVolume);
  }

  /// جملة لشخصية (ملف بـ assets/voices).
  void voice(String clipId) {
    final a = _settings.audio;
    if (a.voiceOn) _engine.playVoice('voices/$clipId.ogg', a.voiceVolume);
  }

  /// الموسيقى بالقوائم بس، وبتوقف جوّا الدق.
  void setInGame(bool value) {
    _inGame = value;
    _applyMusic();
  }

  void appPaused() {
    _appPaused = true;
    _applyMusic();
  }

  void appResumed() {
    _appPaused = false;
    _applyMusic();
  }

  void dispose() => _settings.removeListener(_applyMusic);

  void _applyMusic() {
    final a = _settings.audio;
    _engine.setMusic(_music, playing: a.musicOn && !_inGame && !_appPaused, volume: a.musicVolume);
  }
}
