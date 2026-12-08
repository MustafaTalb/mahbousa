// إعدادات اللاعب: الصوت، وآخر طاولة وشخصيات اختارها. بتنحفظ على الجوال.

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/services/key_value_store.dart';
import 'package:mahbousa/domain/i18n/lang.dart';

@immutable
class AudioSettings {
  final bool musicOn;
  final double musicVolume;
  final bool sfxOn;
  final double sfxVolume;
  final bool voiceOn;
  final double voiceVolume;

  const AudioSettings({
    this.musicOn = true,
    this.musicVolume = 0.35,
    this.sfxOn = true,
    this.sfxVolume = 0.9,
    this.voiceOn = true,
    this.voiceVolume = 1.0,
  });

  AudioSettings copyWith({
    bool? musicOn,
    double? musicVolume,
    bool? sfxOn,
    double? sfxVolume,
    bool? voiceOn,
    double? voiceVolume,
  }) =>
      AudioSettings(
        musicOn: musicOn ?? this.musicOn,
        musicVolume: musicVolume ?? this.musicVolume,
        sfxOn: sfxOn ?? this.sfxOn,
        sfxVolume: sfxVolume ?? this.sfxVolume,
        voiceOn: voiceOn ?? this.voiceOn,
        voiceVolume: voiceVolume ?? this.voiceVolume,
      );
}

class SettingsRepository extends ChangeNotifier {
  SettingsRepository(this._store);

  final KeyValueStore _store;

  AudioSettings _audio = const AudioSettings();
  int _lastTheme = 0;
  List<int> _lastPicks = const <int>[0, 1];

  AudioSettings get audio => _audio;

  /// لغة الكتابة (الأساس إنجليزي). الأصوات إلها إعداد لحال.
  Lang _textLang = Lang.ar;
  Lang get textLang => _textLang;
  set textLang(Lang value) {
    if (value == _textLang) return;
    _textLang = value;
    notifyListeners();
    _store.setString('text_lang', value.name);
  }

  /// لغة أصوات الشخصيات (assets/voices أو assets/voices_en). بالأول متل لغة الكتابة.
  Lang _voiceLang = Lang.ar;
  Lang get voiceLang => _voiceLang;
  set voiceLang(Lang value) {
    if (value == _voiceLang) return;
    _voiceLang = value;
    notifyListeners();
    _store.setString('voice_lang', value.name);
  }

  /// فيلم المقدمة بيطلع أول مرة بس تنفتح اللعبة.
  bool _introSeen = false;
  bool get introSeen => _introSeen;
  set introSeen(bool value) {
    if (value == _introSeen) return;
    _introSeen = value;
    _store.setBool('intro_seen', value);
  }

  /// آخر شكل طاولة (بين لاعبين).
  int get lastTheme => _lastTheme;

  /// آخر شخصيتين [الأبيض، الأسود].
  List<int> get lastPicks => List<int>.unmodifiable(_lastPicks);

  Future<void> load() async {
    const d = AudioSettings();
    _audio = AudioSettings(
      musicOn: _store.getBool('musicOn') ?? d.musicOn,
      musicVolume: _store.getDouble('musicVolume') ?? d.musicVolume,
      sfxOn: _store.getBool('sfxOn') ?? d.sfxOn,
      sfxVolume: _store.getDouble('sfxVolume') ?? d.sfxVolume,
      voiceOn: _store.getBool('voiceOn') ?? d.voiceOn,
      voiceVolume: _store.getDouble('voiceVolume') ?? d.voiceVolume,
    );
    _textLang = _store.getString('text_lang') == 'en' ? Lang.en : Lang.ar;
    final voice = _store.getString('voice_lang');
    _voiceLang = voice == null ? _textLang : (voice == 'ar' ? Lang.ar : Lang.en);
    _introSeen = _store.getBool('intro_seen') ?? false;
    _lastTheme = _store.getInt('lastTheme') ?? 0;
    _lastPicks = <int>[_store.getInt('lastPickWhite') ?? 0, _store.getInt('lastPickBlack') ?? 1];
  }

  /// بيغيّر الإعدادات وبيبلّغ اللي سامعين (الموسيقى بتتأثر فورًا) وبيحفظ.
  void updateAudio(AudioSettings value) {
    _audio = value;
    notifyListeners();
    _store.setBool('musicOn', value.musicOn);
    _store.setDouble('musicVolume', value.musicVolume);
    _store.setBool('sfxOn', value.sfxOn);
    _store.setDouble('sfxVolume', value.sfxVolume);
    _store.setBool('voiceOn', value.voiceOn);
    _store.setDouble('voiceVolume', value.voiceVolume);
  }

  set lastTheme(int value) {
    _lastTheme = value;
    _store.setInt('lastTheme', value);
  }

  set lastPicks(List<int> value) {
    _lastPicks = List<int>.of(value);
    _store.setInt('lastPickWhite', value[0]);
    _store.setInt('lastPickBlack', value[1]);
  }
}
