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
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/core/widgets/rules_dialog.dart';
import 'package:mahbousa/ui/features/intro/views/intro_screen.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/features/settings/view_models/settings_view_model.dart';

const _bg = Color(0xFF1B1210);
const _panel = Color(0xFF2A1D19);
const _cream = Color(0xFFF3E5C8);
const _muted = Color(0xFFBCAAA4);
const _gold = Color(0xFFFFCA28);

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
                Text(l.t('الإعدادات', 'Settings'),
                    style:
                        const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _cream)),
              ],
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(Sp.m, 0, Sp.m, Sp.m),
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
                    title: l.t(
                        'المؤثرات (الزهر، الحجار، الأزرار)', 'Effects (dice, checkers, buttons)'),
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
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                  const SizedBox(height: Sp.s),
                  Wrap(
                    spacing: Sp.m,
                    children: <Widget>[
                      TextButton.icon(
                        key: const Key('settings_rules'),
                        onPressed: () {
                          _audio.play(Sound.click);
                          showRules(context);
                        },
                        icon: const Icon(Icons.menu_book_rounded, color: _gold),
                        label: Text(l.t('القوانين', 'Rules'),
                            style: const TextStyle(
                                color: _cream, fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                      TextButton.icon(
                        key: const Key('settings_intro'),
                        onPressed: () {
                          _audio.play(Sound.click);
                          Navigator.of(context)
                              .push(MaterialPageRoute<void>(builder: (_) => const IntroScreen()));
                        },
                        icon: const Icon(Icons.movie_rounded, color: _gold),
                        label: Text(l.t('فيلم المقدمة', 'Intro film'),
                            style: const TextStyle(
                                color: _cream, fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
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
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF4E342E)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _gold),
              const SizedBox(width: 10),
              Text(title,
                  style: const TextStyle(color: _cream, fontSize: 15, fontWeight: FontWeight.bold)),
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
  Widget _choice(String key, String label, bool on, VoidCallback onTap) {
    return Semantics(
      button: true,
      selected: on,
      child: GestureDetector(
        key: Key(key),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? const Color(0xFF3A1410) : const Color(0xFF1E1412),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: on ? MenuColors.ember : const Color(0xFF4E342E), width: on ? 1.5 : 1),
          ),
          child: Text(label,
              style: TextStyle(
                  color: on ? _cream : _muted, fontSize: 16, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  /// مستوى سكان البيت: 3 أزرار، والتغيير بيصير فورًا (حتى بنص الدق).
  Widget _levels() {
    final lang = context.lang;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF4E342E)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_fire_department, color: _gold),
              const SizedBox(width: 10),
              Text(lang.t('مستوى سكان البيت', "The residents' level"),
                  style: const TextStyle(color: _cream, fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(width: Sp.s),
              Flexible(
                child: Text(
                    lang.t('بيتغيّر فورًا، حتى بنص الدق', 'Takes effect at once, even mid-game'),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 12)),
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
    return Semantics(
      button: true,
      selected: on,
      child: GestureDetector(
        key: Key('settings_level_${l.name}'),
        onTap: () => _chooseLevel(l),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? const Color(0xFF3A1410) : const Color(0xFF1E1412),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: on ? MenuColors.ember : const Color(0xFF4E342E), width: on ? 1.5 : 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i <= l.index; i++)
                Icon(Icons.local_fire_department,
                    size: 16, color: on ? MenuColors.ember : _muted.withValues(alpha: 0.6)),
              const SizedBox(width: Sp.xs),
              Flexible(
                child: Text(levelName(l, context.lang),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: on ? _cream : _muted, fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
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
                style: const TextStyle(color: _cream, fontSize: 15, fontWeight: FontWeight.bold)),
          ),
          Switch(
            value: on,
            activeThumbColor: _gold,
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
            child: Text('${(volume * 100).round()}%', style: const TextStyle(color: _muted)),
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
      backgroundColor: const Color(0xF20E0506),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Sp.m),
        side: BorderSide(color: easier ? MenuColors.cardEdge : const Color(0xFF7A1A14)),
      ),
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
