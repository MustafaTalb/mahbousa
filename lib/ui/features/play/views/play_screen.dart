// بعد "العب": مباراة سريعة ضد روبو (كلاسيك) ولا ضد صاحبك، وطول الشوط.

import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/saved_match_repository.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/core/widgets/menu_header.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/play/view_models/play_view_model.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/features/setup/views/character_picker_screen.dart';
import 'package:mahbousa/ui/features/setup/views/theme_picker_screen.dart';

class PlayScreen extends StatefulWidget {
  const PlayScreen({super.key});

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> {
  late final PlayViewModel _viewModel = PlayViewModel(context.read<SavedMatchRepository>());

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  /// إذا في شوط ما خلص، منسأل قبل ما نبلّش واحد جديد.
  Future<bool> _okToStartNew() async {
    if (!_viewModel.hasUnfinishedMatch) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0E0506),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Sp.m),
          side: const BorderSide(color: MenuColors.cardEdge),
        ),
        title: Text('عندك شوط ما خلص', style: MenuText.item(24, color: MenuColors.ember)),
        content: Text('إذا بلّشت شوط جديد، القديم رح يروح.',
            style: MenuText.small(color: MenuColors.bone, size: 17)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('لا', style: MenuText.item(18, color: MenuColors.dim)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('بلّش جديد', style: MenuText.item(18, color: MenuColors.ember)),
          ),
        ],
      ),
    );
    return ok == true && mounted;
  }

  Future<void> _demon() async {
    if (!await _okToStartNew()) return;
    if (!mounted) return;
    // مباراة سريعة: خصم واحد (روبو) عالأصعب، عالطاولة الكلاسيك، دغري على اختيار الشخصية.
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => CharacterPickerScreen(
            mode: GameMode.vsComputer,
            level: AiLevel.hard,
            target: _viewModel.target,
            theme: boardThemes.first)));
  }

  Future<void> _friend() async {
    if (!await _okToStartNew()) return;
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ThemePickerScreen(
            mode: GameMode.twoPlayers, level: AiLevel.hard, target: _viewModel.target)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MenuColors.bg,
      body: DecoratedBox(
        decoration: menuBackdrop,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Sp.l),
            child: Column(
              children: [
                const MenuHeader(title: 'ضد مين بدك تلعب؟'),
                const SizedBox(height: Sp.m),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _Card(
                          key: const Key('play_quick'),
                          demon: false,
                          title: 'مباراة سريعة',
                          sub: 'ضد روبو، كلاسيك بلا إضافات',
                          onTap: _demon,
                          art: Image.asset(avatarAsset(robot, Mood.happy),
                              fit: BoxFit.cover,
                              errorBuilder: (context, e, s) => const _RobotPlaceholder()),
                        ),
                      ),
                      const SizedBox(width: Sp.l),
                      Expanded(
                        child: _Card(
                          key: const Key('play_friend'),
                          demon: false,
                          title: 'ضد صاحبك',
                          sub: 'لاعبين على نفس الجوال',
                          onTap: _friend,
                          art: const _Humans(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Sp.m),
                SizedBox(
                  height: Sp.touch,
                  child: ListenableBuilder(
                    listenable: _viewModel,
                    builder: (context, _) => Row(
                      children: [
                        Text('الشوط لـ', style: MenuText.item(20, color: MenuColors.ash)),
                        const SizedBox(width: Sp.m),
                        for (final n in PlayViewModel.lengths) ...[
                          _LengthChip(
                            key: Key('len_$n'),
                            n: n,
                            selected: _viewModel.target == n,
                            onTap: () {
                              context.read<AudioRepository>().play(Sound.click);
                              _viewModel.selectTarget(n);
                            },
                          ),
                          const SizedBox(width: Sp.s),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final bool demon;
  final String title;
  final String sub;
  final VoidCallback onTap;
  final Widget art;

  const _Card({
    super.key,
    required this.demon,
    required this.title,
    required this.sub,
    required this.onTap,
    required this.art,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(Sp.m);
    return Semantics(
      button: true,
      label: title,
      child: GestureDetector(
        onTap: () {
          context.read<AudioRepository>().play(Sound.click);
          onTap();
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: MenuColors.card,
            borderRadius: radius,
            border: Border.all(
                color: demon ? const Color(0xFFD50000) : MenuColors.cardEdge, width: 2),
            boxShadow: demon
                ? const [BoxShadow(color: Color(0x59FF1744), blurRadius: 24)]
                : null,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                art,
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Colors.black, Color(0x99000000), Color(0x00000000)],
                      stops: [0, 0.35, 0.65],
                    ),
                  ),
                ),
                Positioned(
                  left: Sp.l,
                  right: Sp.l,
                  bottom: Sp.m,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MenuText.item(30,
                                  color: demon ? MenuColors.ember : MenuColors.bone)
                              .copyWith(
                                  shadows: demon
                                      ? const [Shadow(color: Color(0x80FF3B2F), blurRadius: 12)]
                                      : null)),
                      Text(sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MenuText.small(color: MenuColors.ash, size: 16)),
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
}

/// لحد ما تنرسم صورة روبو.
class _RobotPlaceholder extends StatelessWidget {
  const _RobotPlaceholder();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(bottom: 80),
        child: Center(child: Icon(Icons.smart_toy_outlined, size: 96, color: Color(0xFF4FC3D7))),
      );
}

class _Humans extends StatelessWidget {
  const _Humans();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      // مساحة فوق النص (النص حوالي 80 من تحت)
      final size = ((c.maxHeight - 96) * 0.9).clamp(0.0, 140.0);
      if (size < 40) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Avatar(character: characters[0], mood: Mood.happy, size: size, circle: false),
            const SizedBox(width: Sp.m),
            Avatar(character: characters[2], mood: Mood.happy, size: size, circle: false),
          ],
        ),
      );
    });
  }
}

class _LengthChip extends StatelessWidget {
  final int n;
  final bool selected;
  final VoidCallback onTap;

  const _LengthChip({super.key, required this.n, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'الشوط لـ $n',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 56,
          height: Sp.touch,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: selected ? MenuColors.ember : MenuColors.cardEdge, width: 2),
            boxShadow: selected
                ? const [BoxShadow(color: Color(0x66FF3B2F), blurRadius: 12)]
                : null,
          ),
          child: Text('$n',
              style: MenuText.item(22, color: selected ? MenuColors.ember : MenuColors.ash)),
        ),
      ),
    );
  }
}
