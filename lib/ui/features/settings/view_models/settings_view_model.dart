// إعدادات الصوت ومستوى سكان البيت.

import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/i18n/lang.dart';
import 'package:mahbousa/domain/story/difficulty.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._settings, this._story, {Random? random}) : _rng = random ?? Random() {
    _settings.addListener(notifyListeners);
    _story.addListener(notifyListeners);
  }

  final SettingsRepository _settings;
  final StoryRepository _story;
  final Random _rng;

  AudioSettings get audio => _settings.audio;

  /// لغة الكتابة (الأصوات إلها إعداد لحال).
  Lang get textLang => _settings.textLang;
  set textLang(Lang l) => _settings.textLang = l;

  /// لغة أصوات الشخصيات.
  Lang get voiceLang => _settings.voiceLang;
  set voiceLang(Lang l) => _settings.voiceLang = l;

  void setMusicOn(bool v) => _settings.updateAudio(audio.copyWith(musicOn: v));
  void setMusicVolume(double v) => _settings.updateAudio(audio.copyWith(musicVolume: v));
  void setSfxOn(bool v) => _settings.updateAudio(audio.copyWith(sfxOn: v));
  void setSfxVolume(double v) => _settings.updateAudio(audio.copyWith(sfxVolume: v));
  void setVoiceOn(bool v) => _settings.updateAudio(audio.copyWith(voiceOn: v));
  void setVoiceVolume(double v) => _settings.updateAudio(audio.copyWith(voiceVolume: v));

  /// مستوى سكان البيت (القصة والمباراة السريعة ضدهن).
  AiLevel get level => _story.playLevel;

  /// بيغيّر المستوى (بيصير فورًا، حتى بنص الدق)، وبيرجّع جملة استهزاء أو تحدّي، أو null إذا ما تغيّر.
  String? setLevel(AiLevel l) {
    final from = level;
    if (l == from) return null;
    _story.level = l;
    return levelTaunt(from, l, female: _story.heroId == 'yasmin', rng: _rng, lang: textLang);
  }

  @override
  void dispose() {
    _settings.removeListener(notifyListeners);
    _story.removeListener(notifyListeners);
    super.dispose();
  }
}
