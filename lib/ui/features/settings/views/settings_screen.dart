import 'package:flutter/material.dart';

import 'package:mahbousa/audio/music.dart';
import 'package:mahbousa/audio/sfx.dart';
import 'package:mahbousa/characters/characters.dart';
import 'package:mahbousa/settings/app_settings.dart';

const _bg = Color(0xFF1B1210);
const _panel = Color(0xFF2A1D19);
const _cream = Color(0xFFF3E5C8);
const _muted = Color(0xFFBCAAA4);
const _gold = Color(0xFFFFCA28);

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  void _changed() {
    setState(() {});
    AppSettings.save();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () {
                    Sfx.play(Sound.click);
                    Navigator.of(context).maybePop();
                  },
                  icon: const Icon(Icons.arrow_back),
                  color: _cream,
                ),
                const Text('الإعدادات',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: _cream)),
              ],
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  _section(
                    icon: Icons.music_note,
                    title: 'الموسيقى',
                    on: AppSettings.musicOn,
                    volume: AppSettings.musicVolume,
                    onToggle: (v) {
                      AppSettings.musicOn = v;
                      Music.apply();
                      _changed();
                    },
                    onVolume: (v) {
                      AppSettings.musicVolume = v;
                      Music.setVolume(v);
                      setState(() {});
                    },
                    onVolumeEnd: (_) => _changed(),
                  ),
                  _section(
                    icon: Icons.graphic_eq,
                    title: 'المؤثرات (الزهر، الحجار، الأزرار)',
                    on: AppSettings.sfxOn,
                    volume: AppSettings.sfxVolume,
                    onToggle: (v) {
                      AppSettings.sfxOn = v;
                      _changed();
                      Sfx.play(Sound.click);
                    },
                    onVolume: (v) => setState(() => AppSettings.sfxVolume = v),
                    onVolumeEnd: (_) {
                      _changed();
                      Sfx.play(Sound.move);
                    },
                  ),
                  _section(
                    icon: Icons.record_voice_over,
                    title: 'أصوات الشخصيات',
                    on: AppSettings.voiceOn,
                    volume: AppSettings.voiceVolume,
                    onToggle: (v) {
                      AppSettings.voiceOn = v;
                      _changed();
                    },
                    onVolume: (v) =>
                        setState(() => AppSettings.voiceVolume = v),
                    onVolumeEnd: (_) {
                      _changed();
                      final line = CharacterLines.pick('hajji', 'gloat');
                      if (line != null) Sfx.voice(line.id);
                    },
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'أصوات الشخصيات: أصوات عربية عصبية (أردني، لبناني، سعودي، سوري). الضحكات الشريرة وأصوات الزهر من مكتبات مجانية CC0.',
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section({
    required IconData icon,
    required String title,
    required bool on,
    required double volume,
    required ValueChanged<bool> onToggle,
    required ValueChanged<double> onVolume,
    required ValueChanged<double> onVolumeEnd,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF4E342E)),
      ),
      child: Row(
        children: [
          Icon(icon, color: _gold),
          const SizedBox(width: 10),
          SizedBox(
            width: 220,
            child: Text(title,
                style: const TextStyle(
                    color: _cream, fontSize: 15, fontWeight: FontWeight.bold)),
          ),
          Switch(
            value: on,
            activeColor: _gold,
            onChanged: onToggle,
          ),
          Expanded(
            child: Slider(
              value: volume,
              onChanged: on ? onVolume : null,
              onChangeEnd: onVolumeEnd,
              activeColor: _gold,
            ),
          ),
          SizedBox(
            width: 44,
            child: Text('${(volume * 100).round()}%',
                style: const TextStyle(color: _muted)),
          ),
        ],
      ),
    );
  }
}
