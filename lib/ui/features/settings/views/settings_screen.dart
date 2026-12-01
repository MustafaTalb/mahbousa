import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/lines_repository.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/ui/features/settings/view_models/settings_view_model.dart';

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
  late final SettingsViewModel _viewModel = SettingsViewModel(context.read<SettingsRepository>());
  late final AudioRepository _audio = context.read<AudioRepository>();

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => _build(context, _viewModel.audio),
    );
  }

  Widget _build(BuildContext context, AudioSettings a) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () {
                    _audio.play(Sound.click);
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
                    on: a.musicOn,
                    volume: a.musicVolume,
                    onToggle: _viewModel.setMusicOn,
                    onVolume: _viewModel.setMusicVolume,
                    onVolumeEnd: (_) {},
                  ),
                  _section(
                    icon: Icons.graphic_eq,
                    title: 'المؤثرات (الزهر، الحجار، الأزرار)',
                    on: a.sfxOn,
                    volume: a.sfxVolume,
                    onToggle: (v) {
                      _viewModel.setSfxOn(v);
                      _audio.play(Sound.click);
                    },
                    onVolume: _viewModel.setSfxVolume,
                    onVolumeEnd: (_) => _audio.play(Sound.move),
                  ),
                  _section(
                    icon: Icons.record_voice_over,
                    title: 'أصوات الشخصيات',
                    on: a.voiceOn,
                    volume: a.voiceVolume,
                    onToggle: _viewModel.setVoiceOn,
                    onVolume: _viewModel.setVoiceVolume,
                    onVolumeEnd: (_) {
                      final line = context.read<LinesRepository>().pick('hajji', 'gloat');
                      if (line != null) _audio.voice(line.id);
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
