import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/lines_repository.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/difficulty.dart';
import 'package:mahbousa/ui/core/theme/bronze.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/widgets/controls.dart';
import 'package:mahbousa/ui/core/widgets/menu_header.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/core/widgets/rules_dialog.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/features/settings/view_models/settings_view_model.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.taunter});

  /// الساكن اللي بيحكي جملة تغيير المستوى (خصمك بالدق، أو ساكن القصة الحالي).
  final Character? taunter;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final SettingsViewModel _viewModel =
      SettingsViewModel(context.read<SettingsRepository>(), context.read<StoryRepository>());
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
    final l = context.lang;
    return Scaffold(
      backgroundColor: MenuColors.bg,
      body: DecoratedBox(
        decoration: menuBackdrop,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Sp.l, Sp.l, Sp.l, 0),
            child: Column(
              children: [
                MenuHeader(title: l.t('الإعدادات', 'Settings')),
                const SizedBox(height: Sp.s),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: Sp.m),
                    children: [
                      _language(),
                      _voiceLanguage(),
                      _levels(),
                      _section(
                        icon: Icons.music_note,
                        title: l.t('الموسيقى', 'Music'),
                        on: a.musicOn,
                        volume: a.musicVolume,
                        onToggle: _viewModel.setMusicOn,
                        onVolume: _viewModel.setMusicVolume,
                        onVolumeEnd: (_) {},
                      ),
                      _section(
                        icon: Icons.graphic_eq,
                        title: l.t('المؤثرات (الزهر، الحجار، الأزرار)',
                            'Effects (dice, checkers, buttons)'),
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
                        title: l.t('أصوات الشخصيات', 'Character voices'),
                        on: a.voiceOn,
                        volume: a.voiceVolume,
                        onToggle: _viewModel.setVoiceOn,
                        onVolume: _viewModel.setVoiceVolume,
                        onVolumeEnd: (_) {
                          final line = context.read<LinesRepository>().pick('hajji', 'gloat');
                          if (line != null) _audio.voice(line.id);
                        },
                      ),
                      const SizedBox(height: Sp.s),
                      Text(
                        l.t('أصوات الشخصيات أصوات أصلية بالذكاء الاصطناعي. الضحكات الشريرة وأصوات الزهر من مكتبات مجانية CC0.',
                            'Character voices are original AI voices. The evil laughs and dice sounds come from free CC0 libraries.'),
                        style: MenuText.small(size: 13),
                      ),
                      const SizedBox(height: Sp.s),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          key: const Key('settings_rules'),
                          onPressed: () {
                            _audio.play(Sound.click);
                            showRules(context);
                          },
                          icon: const Icon(Icons.menu_book_rounded, color: bronzeLight),
                          label: Text(l.t('القوانين', 'Rules'), style: MenuText.item(18)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// لغة الكتابة: إنجليزي أو عربي (الأصوات إلها إعداد لحال).
  Widget _language() {
    final l = context.lang;
    return _langPanel(
      icon: Icons.translate,
      title: l.t('لغة الكتابة', 'Text language'),
      key: 'settings_lang',
      value: l,
      onPick: (v) {
        if (_viewModel.textLang == v) return;
        _audio.play(Sound.click);
        _viewModel.textLang = v;
      },
    );
  }

  /// لغة أصوات الشخصيات: بتسمّعك جملة باللغة الجديدة.
  Widget _voiceLanguage() {
    final l = context.lang;
    return _langPanel(
      icon: Icons.record_voice_over,
      title: l.t('لغة الأصوات', 'Voice language'),
      key: 'settings_voice',
      value: _viewModel.voiceLang,
      onPick: (v) {
        if (_viewModel.voiceLang == v) return;
        _viewModel.voiceLang = v;
        final line = context.read<LinesRepository>().pick('hajji', 'gloat');
        if (line != null) _audio.voice(line.id);
      },
    );
  }

  Widget _langPanel({
    required IconData icon,
    required String title,
    required String key,
    required Lang value,
    required void Function(Lang) onPick,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Sp.m),
      decoration: _divider,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: bronzeLight, size: 22),
              const SizedBox(width: Sp.s),
              Text(title, style: MenuText.item(18)),
            ],
          ),
          const SizedBox(height: Sp.s),
          Row(
            children: [
              Expanded(
                  child: _choice('${key}_en', 'English', value == Lang.en, () => onPick(Lang.en))),
              const SizedBox(width: Sp.s),
              Expanded(
                  child: _choice('${key}_ar', 'العربية', value == Lang.ar, () => onPick(Lang.ar))),
            ],
          ),
        ],
      ),
    );
  }

  /// زر اختيار (اللغة).
  Widget _choice(String key, String label, bool on, VoidCallback onTap) =>
      ChoiceTile(key: Key(key), label: label, selected: on, onTap: onTap);

  /// مستوى سكان البيت: 3 أزرار، والتغيير بيصير فورًا (حتى بنص الدق).
  Widget _levels() {
    final lang = context.lang;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Sp.m),
      decoration: _divider,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_fire_department, color: bronzeLight, size: 22),
              const SizedBox(width: Sp.s),
              Text(lang.t('مستوى سكان البيت', "The residents' level"), style: MenuText.item(18)),
              const SizedBox(width: Sp.s),
              Flexible(
                child: Text(
                    lang.t('بيتغيّر فورًا، حتى بنص الدق', 'Takes effect at once, even mid-game'),
                    overflow: TextOverflow.ellipsis,
                    style: MenuText.small(size: 13)),
              ),
            ],
          ),
          const SizedBox(height: Sp.s),
          Row(
            children: [
              for (final l in AiLevel.values) ...[
                if (l != AiLevel.values.first) const SizedBox(width: Sp.s),
                Expanded(child: _levelButton(l)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _levelButton(AiLevel l) {
    final on = _viewModel.level == l;
    return ChoiceTile(
      key: Key('settings_level_${l.name}'),
      label: levelName(l, context.lang),
      selected: on,
      onTap: () => _chooseLevel(l),
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i <= l.index; i++)
            Icon(Icons.local_fire_department,
                size: 16, color: on ? MenuColors.ember : MenuColors.dim.withValues(alpha: 0.6)),
        ],
      ),
    );
  }

  Future<void> _chooseLevel(AiLevel l) async {
    final from = _viewModel.level;
    final line = _viewModel.setLevel(l);
    if (line == null) return;
    final easier = l.index < from.index;
    _audio.play(easier ? Sound.lose : Sound.ready);
    await showDialog<void>(
      context: context,
      builder: (context) => _TauntDialog(
        title: levelName(l, context.langNow),
        line: line,
        easier: easier,
        taunter: widget.taunter,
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
      padding: const EdgeInsets.symmetric(vertical: Sp.s),
      decoration: _divider,
      child: Row(
        children: [
          Icon(icon, color: bronzeLight, size: 22),
          const SizedBox(width: Sp.s),
          SizedBox(width: 240, child: Text(title, style: MenuText.item(18))),
          Switch(value: on, onChanged: onToggle),
          Expanded(
            child: Slider(
              value: volume,
              onChanged: on ? onVolume : null,
              onChangeEnd: onVolumeEnd,
            ),
          ),
          SizedBox(
            width: 48,
            child: Text('${(volume * 100).round()}%', style: MenuText.small(size: 15)),
          ),
        ],
      ),
    );
  }
}

/// جملة الساكن لما يتغيّر المستوى: وجهه (بيضحك عليك أو معصّب) والحكي.
class _TauntDialog extends StatelessWidget {
  const _TauntDialog({required this.title, required this.line, required this.easier, this.taunter});

  final String title;
  final String line;
  final bool easier;
  final Character? taunter;

  @override
  Widget build(BuildContext context) {
    final t = taunter;
    return Dialog(
      key: const Key('level_taunt'),
      insetPadding: const EdgeInsets.symmetric(horizontal: Sp.xl, vertical: Sp.m),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Sp.l, Sp.m, Sp.l, Sp.s),
          child: Row(
            children: [
              if (t != null) ...[
                Avatar(
                  character: t,
                  mood: easier ? Mood.laugh : Mood.angry,
                  size: 96,
                  circle: false,
                  borderColor: easier ? MenuColors.cardEdge : MenuColors.blood,
                ),
                const SizedBox(width: Sp.l),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: MenuText.titleStyle(24).copyWith(height: 1.6)),
                    const SizedBox(height: Sp.s),
                    Text(line, style: MenuText.item(18).copyWith(height: 1.7)),
                    const SizedBox(height: Sp.m),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        key: const Key('level_taunt_ok'),
                        onPressed: () {
                          context.read<AudioRepository>().play(Sound.click);
                          Navigator.of(context).pop();
                        },
                        child: Text(
                            easier
                                ? context.lang.t('ماشي...', 'Fine...')
                                : context.lang.t('يلّا!', 'Bring it!'),
                            style: MenuText.item(18, color: MenuColors.ember)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// خط نحاسي رفيع بين أقسام الإعدادات (بدل الصناديق).
final BoxDecoration _divider = BoxDecoration(
  border: Border(bottom: BorderSide(color: bronzeLine.withValues(alpha: 0.25))),
);
