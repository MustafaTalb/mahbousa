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

  /// موسيقى جوّا الدق (وضع القصة: لكل ساكن موسيقته)، أو null = سكوت.
  String? _gameMusic;

  /// جوّا الدق الموسيقى أوطى، لحتى ما تزعج.
  static const double gameMusicFactor = 0.7;

  /// موسيقى غرفة من وضع القصة (tool/make_story_music.py).
  static String storyMusic(String chapterId) => 'music/story_$chapterId.ogg';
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

  /// موسيقى القوائم بتوقف جوّا الدق؛ إذا في [music] (القصة) بتشتغل هي بصوت أوطى.
  void setInGame(bool value, {String? music}) {
    _inGame = value;
    _gameMusic = value ? music : null;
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
    final game = _gameMusic;
    if (_inGame && game != null) {
      _engine.setMusic(game, playing: a.musicOn && !_appPaused, volume: a.musicVolume * gameMusicFactor);
      return;
    }
    _engine.setMusic(_music, playing: a.musicOn && !_inGame && !_appPaused, volume: a.musicVolume);
  }
}
