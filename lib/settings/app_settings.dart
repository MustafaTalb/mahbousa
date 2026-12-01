// إعدادات الصوت، بتنحفظ على الجوال.

import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  AppSettings._();

  static bool musicOn = true;
  static double musicVolume = 0.35;
  static bool sfxOn = true;
  static double sfxVolume = 0.9;
  static bool voiceOn = true;
  static double voiceVolume = 1.0;

  static Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      musicOn = p.getBool('musicOn') ?? musicOn;
      musicVolume = p.getDouble('musicVolume') ?? musicVolume;
      sfxOn = p.getBool('sfxOn') ?? sfxOn;
      sfxVolume = p.getDouble('sfxVolume') ?? sfxVolume;
      voiceOn = p.getBool('voiceOn') ?? voiceOn;
      voiceVolume = p.getDouble('voiceVolume') ?? voiceVolume;
    } catch (_) {}
  }

  static Future<void> save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('musicOn', musicOn);
      await p.setDouble('musicVolume', musicVolume);
      await p.setBool('sfxOn', sfxOn);
      await p.setDouble('sfxVolume', sfxVolume);
      await p.setBool('voiceOn', voiceOn);
      await p.setDouble('voiceVolume', voiceVolume);
    } catch (_) {}
  }
}
