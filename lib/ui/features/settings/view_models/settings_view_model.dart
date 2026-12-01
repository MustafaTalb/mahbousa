// إعدادات الصوت.

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/repositories/settings_repository.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._settings) {
    _settings.addListener(notifyListeners);
  }

  final SettingsRepository _settings;

  AudioSettings get audio => _settings.audio;

  void setMusicOn(bool v) => _settings.updateAudio(audio.copyWith(musicOn: v));
  void setMusicVolume(double v) => _settings.updateAudio(audio.copyWith(musicVolume: v));
  void setSfxOn(bool v) => _settings.updateAudio(audio.copyWith(sfxOn: v));
  void setSfxVolume(double v) => _settings.updateAudio(audio.copyWith(sfxVolume: v));
  void setVoiceOn(bool v) => _settings.updateAudio(audio.copyWith(voiceOn: v));
  void setVoiceVolume(double v) => _settings.updateAudio(audio.copyWith(voiceVolume: v));

  @override
  void dispose() {
    _settings.removeListener(notifyListeners);
    super.dispose();
  }
}
