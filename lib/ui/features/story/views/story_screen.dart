// وضع القصة "البيت": أول مرة بتختار شخصيتك، وبعدين غرف البيت وحدة ورا التانية.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/ability.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/difficulty.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/core/widgets/menu_header.dart';
import 'package:mahbousa/ui/features/game/widgets/story_hud.dart';
import 'package:mahbousa/ui/features/story/view_models/story_view_model.dart';
import 'package:mahbousa/ui/features/story/story_flow.dart';
import 'package:mahbousa/ui/features/story/views/chapter_intro_screen.dart';

class StoryScreen extends StatefulWidget {
  const StoryScreen({super.key});

  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen> {
  late final StoryViewModel _vm = StoryViewModel(context.read<StoryRepository>());

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  void _click() => context.read<AudioRepository>().play(Sound.click);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MenuColors.bg,
      body: DecoratedBox(
        decoration: menuBackdrop,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Sp.l),
            child: ListenableBuilder(
              listenable: _vm,
              builder: (context, _) {
                final hero = _vm.hero;
                final pickLevel = hero == null && _vm.level == null;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    MenuHeader(
                        title: pickLevel
                            ? context.lang.t('شو مستواك؟', "What's your level?")
                            : hero == null
                                ? context.lang.t('مين بدك تكون؟', 'Who do you want to be?')
                                : context.lang.t('البيت', 'The House')),
                    const SizedBox(height: Sp.s),
                    Expanded(
                        child: pickLevel
                            ? _levelPicker()
                            : hero == null
                                ? _heroPicker()
                                : _house(hero)),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// قبل الأبطال: مستوى السكان كلهم بهالقصة.
  Widget _levelPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
            context.lang.t(
                'ورثت بيت جدك القديم بالشام. بالغرفة المهجورة الطاولة مصفوفة، والباب انقفل وراك. '
                    'لتطلع لازم تغلب سكان البيت واحد واحد.',
                "You inherited your grandfather's old house in Damascus. In the abandoned room the board is set, and the door locked behind you. "
                    'To get out, you must beat the residents of the house one by one.'),
            style: MenuText.small(color: MenuColors.ash, size: 16)),
        const SizedBox(height: Sp.m),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final l in AiLevel.values) ...[
                Expanded(child: _levelCard(l)),
                if (l != AiLevel.values.last) const SizedBox(width: Sp.m),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _levelCard(AiLevel l) {
    final flames = l.index + 1;
    return _Tile(
      key: Key('level_${l.name}'),
      onTap: () {
        _click();
        _vm.chooseLevel(l);
      },
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 3; i++)
                    Icon(Icons.local_fire_department,
                        size: 28, color: i < flames ? MenuColors.ember : MenuColors.cardEdge),
                ],
              ),
              const SizedBox(height: Sp.s),
              Text(levelName(l, context.lang),
                  textAlign: TextAlign.center, style: MenuText.item(24)),
              const SizedBox(height: Sp.s),
              Text(levelDesc(l, context.lang),
                  textAlign: TextAlign.center,
                  style: MenuText.small(color: MenuColors.ash, size: 15)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                  context.lang.t(
                      'المستوى: ${levelName(_vm.playLevel, context.lang)}. ورثت بيت جدك، ولتطلع منو لازم تغلب سكانو.',
                      "Level: ${levelName(_vm.playLevel, context.lang)}. You inherited your grandfather's house; to get out, beat its residents."),
                  style: MenuText.small(color: MenuColors.ash, size: 16)),
            ),
            if (_vm.level != null)
              TextButton(
                key: const Key('change_level'),
                onPressed: () {
                  _click();
                  _vm.chooseLevel(null);
                },
                child: Text(context.lang.t('غيّر المستوى', 'Change level'),
                    style: MenuText.small(color: MenuColors.dim, size: 15)),
              ),
          ],
        ),
        const SizedBox(height: Sp.m),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final c in characters) ...[
                Expanded(child: _heroCard(c)),
                if (c != characters.last) const SizedBox(width: Sp.m),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _heroCard(Character c) {
    final a = abilityOf(c.id);
    return _Tile(
      key: Key('hero_${c.id}'),
      onTap: () {
        _click();
        _vm.chooseHero(c);
        // القصة لسا ما خلصت: دغري على المشهد الجاي.
        final repo = context.read<StoryRepository>();
        if (!repo.finished) {
          Navigator.of(context)
              .pushReplacement(MaterialPageRoute<void>(builder: (_) => storyFlowScreen(repo)));
        }
      },
      child: LayoutBuilder(builder: (context, box) {
        final size = (box.maxHeight * 0.42).clamp(40.0, 120.0);
        return SingleChildScrollView(
          child: Column(
            children: [
              Avatar(character: c, mood: Mood.happy, size: size, circle: false),
              const SizedBox(height: Sp.s),
              Text(c.name.of(context.lang),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: MenuText.item(20)),
              const SizedBox(height: Sp.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(abilityIcon(a), size: 18, color: const Color(0xFF80DEEA)),
                  const SizedBox(width: Sp.xs),
                  Text(abilityName(a, context.lang),
                      style: MenuText.small(color: const Color(0xFF80DEEA), size: 16)),
                ],
              ),
              Text(abilityDesc(a, context.lang),
                  textAlign: TextAlign.center, style: MenuText.small(size: 14)),
            ],
          ),
        );
      }),
    );
  }

  Widget _house(Character hero) {
    final rooms = _vm.rooms;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Avatar(character: hero, size: 36),
            const SizedBox(width: Sp.s),
            Expanded(
              child: Text(
                  '${hero.name.of(context.lang)} • ${abilityName(abilityOf(hero.id), context.lang)} • ${levelName(_vm.playLevel, context.lang)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MenuText.small(color: MenuColors.ash, size: 16)),
            ),
            const Icon(Icons.star, color: MenuColors.gold, size: 20),
            Text(' ${_vm.totalStars} / ${_vm.maxStars}',
                style: MenuText.small(color: MenuColors.gold, size: 16)),
            const SizedBox(width: Sp.m),
            TextButton(
              key: const Key('change_hero'),
              onPressed: () {
                _click();
                _vm.changeHero();
              },
              child: Text(context.lang.t('غيّر الشخصية', 'Change character'),
                  style: MenuText.small(color: MenuColors.dim, size: 15)),
            ),
          ],
        ),
        const SizedBox(height: Sp.s),
        Expanded(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: rooms.length,
            separatorBuilder: (context, i) => const SizedBox(width: Sp.m),
            itemBuilder: (context, i) => LayoutBuilder(
              builder: (context, box) =>
                  SizedBox(width: box.maxHeight * 0.72, child: _roomCard(rooms[i], i)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _roomCard(RoomInfo r, int i) {
    final ch = r.chapter;
    final locked = !r.unlocked;
    return _Tile(
      key: Key('room_${ch.id}'),
      dim: locked,
      onTap: locked
          ? null
          : () {
              _click();
              Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => ChapterIntroScreen(story: _vm.contextFor(ch), replay: true)));
            },
      child: LayoutBuilder(builder: (context, box) {
        final size = (box.maxHeight * 0.4).clamp(40.0, 140.0);
        return Column(
          children: [
            Text('${i + 1}. ${ch.room.of(context.lang)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MenuText.item(18, color: MenuColors.ash)),
            const SizedBox(height: Sp.s),
            if (locked)
              SizedBox(
                  height: size,
                  child: Icon(Icons.lock, size: size * 0.5, color: MenuColors.cardEdge))
            else
              Avatar(character: ch.villain, size: size, circle: false),
            const SizedBox(height: Sp.s),
            Text(locked ? context.lang.t('؟؟؟', '???') : ch.villain.name.of(context.lang),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MenuText.item(20, color: locked ? MenuColors.dim : MenuColors.ember)),
            if (!locked)
              Text(
                  ch.curses.isEmpty
                      ? context.lang.t('بدون لعنة', 'No curse')
                      : ch.curses.map((c) => curseName(c, context.lang)).join(' + '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MenuText.small(size: 14)),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var s = 0; s < 3; s++)
                  Icon(s < r.stars ? Icons.star : Icons.star_border,
                      size: 22, color: s < r.stars ? MenuColors.gold : MenuColors.cardEdge),
              ],
            ),
          ],
        );
      }),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.child, required this.onTap, this.dim = false});

  final Widget child;
  final VoidCallback? onTap;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      enabled: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(Sp.m),
          decoration: BoxDecoration(
            color: MenuColors.card,
            borderRadius: BorderRadius.circular(Sp.m),
            border:
                Border.all(color: dim ? MenuColors.cardEdge : const Color(0xFF7A1A14), width: 2),
            boxShadow: dim ? null : const [BoxShadow(color: Color(0x33FF1744), blurRadius: 16)],
          ),
          child: child,
        ),
      ),
    );
  }
}
