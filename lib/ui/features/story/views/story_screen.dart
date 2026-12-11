// وضع القصة "البيت": أول مرة بتختار شخصيتك، وبعدين غرف البيت وحدة ورا التانية.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/theme/bronze.dart';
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
import 'package:mahbousa/ui/core/images.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/core/widgets/menu_header.dart';
import 'package:mahbousa/ui/core/widgets/portrait_card.dart';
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
  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;
    // اللي بعد هالشاشة: مشهد الفصل الجاي، وصور بداية الغرف المفتوحة (كبسة عالكرت)
    final repo = context.read<StoryRepository>();
    final intros = <String>[
      for (final (i, c) in chapters.indexed)
        if (repo.unlocked(i)) 'assets/story/intro_${c.villain.id}.webp',
    ];
    // شاشة الغرف (وضع التجربة أو بعد النهاية): صور الغرف أول؛ غير هيك مشهد الفصل الجاي أول
    final roomsFirst = repo.testUnlock || repo.finished;
    () async {
      if (roomsFirst) await precacheFull(context, intros);
      if (!mounted) return;
      await precacheStoryNext(context, repo);
      if (!mounted || roomsFirst) return;
      await precacheFull(context, intros);
    }();
  }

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
    final lang = context.lang;
    return PortraitCard(
      key: Key('hero_${c.id}'),
      image: cardAsset(c),
      imageAlign: const Alignment(0, -0.35),
      title: c.name.of(lang),
      details: [CardTag(label: abilityName(a, lang), icon: abilityIcon(a))],
      extra: [CardNote(abilityDesc(a, lang), maxLines: 3)],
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
                  SizedBox(width: box.maxHeight * 0.72, child: _roomCard(rooms[i])),
            ),
          ),
        ),
      ],
    );
  }

  Widget _roomCard(RoomInfo r) {
    final ch = r.chapter;
    final locked = !r.unlocked;
    final lang = context.lang;
    return PortraitCard(
      key: Key('room_${ch.id}'),
      locked: locked,
      image: locked ? null : cardAsset(ch.villain),
      imageAlign: const Alignment(0, -0.4),
      title: locked ? lang.t('؟؟؟', '???') : ch.villain.name.of(lang),
      titleColor: MenuColors.ember,
      details: [
        if (!locked)
          CardTag(
              label: ch.curses.isEmpty
                  ? lang.t('بدون لعنة', 'No curse')
                  : ch.curses.map((c) => curseName(c, lang)).join(' + '),
              color: MenuColors.ash),
      ],
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var s = 0; s < 3; s++)
            Icon(s < r.stars ? Icons.star : Icons.star_border,
                size: 20, color: s < r.stars ? MenuColors.gold : MenuColors.cardEdge),
        ],
      ),
      onTap: locked
          ? null
          : () {
              _click();
              Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => ChapterIntroScreen(story: _vm.contextFor(ch), replay: true)));
            },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.child, required this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      enabled: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(Sp.m),
          // نفس إطار كروت الشخصيات: نحاس على عتمة
          decoration: BoxDecoration(
            color: MenuColors.card,
            borderRadius: BorderRadius.circular(Sp.s + 2),
            border: Border.all(color: bronzeLine, width: 1.5),
            boxShadow: const [
              BoxShadow(color: Color(0xCC000000), blurRadius: 14, offset: Offset(0, 6)),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
