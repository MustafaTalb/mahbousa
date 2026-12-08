// كل الصوت باللعبة: مؤثرات، أصوات الشخصيات، وموسيقى القوائم، حسب الإعدادات.

import 'dart:async';
import 'dart:collection';

import 'package:flutter/services.dart';

import 'package:mahbousa/data/services/audio_engine.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/domain/i18n/lang.dart';

enum Sound { click, dice, move, pin, grab, smash, khashab, bearoff, win, lose, slap, door, ready }

class AudioRepository {
  AudioRepository(
      {required AudioEngine engine, required SettingsRepository settings, this.englishClips})
      : _engine = engine,
        _settings = settings {
    _settings.addListener(_applyMusic);
  }

  final AudioEngine _engine;
  final SettingsRepository _settings;

  static const String _music = 'music/bg.ogg';
  static String _effect(Sound s) => 'sounds/${s.name}.wav';

  bool _inGame = false;

  /// الجمل بالدور: وحدة ورا التانية، ما حدا بيحكي فوق التاني.
  final Queue<_Voice> _voiceQueue = Queue<_Voice>();
  bool _speaking = false;

  /// جملة استنت أكتر من هيك بالدور بتنلغى (صارت قديمة).
  static const Duration staleVoice = Duration(seconds: 6);

  /// استراحة صغيرة بين جملة والتانية.
  static const Duration voiceGap = Duration(milliseconds: 250);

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

  /// الجمل اللي إلها صوت إنجليزي ([englishClipsIn])؛ null = كلها (بالتستات).
  final Set<String>? englishClips;

  /// أسماء ملفات assets/voices_en من الـ manifest. جملة ما إلها ملف إنجليزي بتنحكى بالعربي.
  static Future<Set<String>> englishClipsIn(AssetBundle bundle) async {
    const dir = 'assets/voices_en/';
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(bundle);
      return <String>{
        for (final a in manifest.listAssets())
          if (a.startsWith(dir) && a.endsWith('.ogg')) a.substring(dir.length, a.length - 4),
      };
    } catch (_) {
      return const <String>{};
    }
  }

  /// ملف الجملة: بالإنجليزي من assets/voices_en إذا موجود (الضحكات ما إلها لغة، بتضل بـ assets/voices).
  String _voicePath(String clipId) => _settings.voiceLang == Lang.en &&
          !clipId.startsWith('laugh_') &&
          (englishClips?.contains(clipId) ?? true)
      ? 'voices_en/$clipId.ogg'
      : 'voices/$clipId.ogg';

  /// جملة لشخصية (ملف بـ assets/voices)، بالدور بعد اللي قبلها.
  /// [onStart] بينادى لحظة ما تبلّش (لتطلع الفقاعة مع الصوت)، أو فورًا إذا الأصوات مسكّرة.
  /// إذا انلغت (قديمة) ما بينادى.
  void voice(String clipId, {void Function()? onStart}) {
    if (!_settings.audio.voiceOn) {
      onStart?.call();
      return;
    }
    _voiceQueue.add(_Voice(clipId, onStart, Stopwatch()..start()));
    // ما منكدّس كتير: الأقدم بيروح.
    while (_voiceQueue.length > 3) {
      _voiceQueue.removeFirst();
    }
    unawaited(_nextVoice());
  }

  Future<void> _nextVoice() async {
    if (_speaking) return;
    _speaking = true;
    try {
      while (_voiceQueue.isNotEmpty) {
        final v = _voiceQueue.removeFirst();
        if (v.waited.elapsed > staleVoice) continue;
        v.onStart?.call();
        final a = _settings.audio;
        if (a.voiceOn) await _engine.playVoice(_voicePath(v.clipId), a.voiceVolume);
        await Future<void>.delayed(voiceGap);
      }
    } finally {
      _speaking = false;
    }
  }

  /// موسيقى القوائم بتوقف جوّا الدق؛ إذا في [music] (القصة) بتشتغل هي بصوت أوطى.
  void setInGame(bool value, {String? music}) {
    _inGame = value;
    _gameMusic = value ? music : null;
    _applyMusic();
  }

  /// فيلم المقدمة شغّال: الموسيقى بتسكت لحتى يخلص.
  void setFilm(bool value) {
    _film = value;
    _applyMusic();
  }

  bool _film = false;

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
      _engine.setMusic(game,
          playing: a.musicOn && !_appPaused && !_film, volume: a.musicVolume * gameMusicFactor);
      return;
    }
    _engine.setMusic(_music,
        playing: a.musicOn && !_inGame && !_appPaused && !_film, volume: a.musicVolume);
  }
}

class _Voice {
  _Voice(this.clipId, this.onStart, this.waited);

  final String clipId;
  final void Function()? onStart;
  final Stopwatch waited;
}
