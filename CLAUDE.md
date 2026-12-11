# المحبوسة (Mahbousa): Claude Code guide

**Start every session by reading this file, then `docs/handoff.md`** (current state, open feedback, first steps).

## 1. The game

A Flutter game of **Tawla Mahbousa** (طاولة المحبوسة), the Levantine backgammon variant also called Plakoto.
It is Android-first, landscape only, with an Arabic RTL UI in Levantine dialect and a dark horror mood.

- **Modes:**
  - **Story "البيت":** 8 duels against the residents of a haunted Damascene house. Each resident has a curse; each
    hero has an ability.
  - **Quick match:** against روبو, or against any villain you have beaten.
  - **Two players:** on the same phone.
- **Feel:** original AI art for characters, boards and cutscenes; voiced lines (Gemini TTS); per-room music;
  sounds and animations (pins, khashab, slaps, the cellar's burning candles and fire, the gravedigger's stealing hand).
- **The computer:** a neural net trained by self-play on these exact rules. It beats the old hand-tuned AI
  71% of games, 420:122 in points.

## 2. The owner (Mustafa)

- **Language:** reply in **Arabic, Levantine dialect**, short and phone-friendly. He reads only Arabic or English;
  never write progress notes in other languages.
- **Replies: short, only what matters** (standing request, to save tokens). Talk normally, but give the
  summary and the important points only: no long explanations, no lists of options he didn't ask for, no
  repeating what he already knows.
- **Time zone:** Saudi time (UTC+3).
- **Background:** a Flutter developer back after a break, so technical terms are fine; keep explanations short.
- **What he cares about:** feel (visuals, animations, sounds, characters). A screenshot from him is the spec.
  He tests on a Samsung phone.
- **A flaw you see is a stop:** if you notice something wrong in art or a result (broken shapes, wrong layout,
  weak quality), do not ship it with a warning. Fix it or redo it; if you can't, show it as rejected and say why.
- **How he works:** wants action, few questions. Offer a recommendation, not a survey. If his request contradicts
  an earlier choice, say so in one line and follow his latest explicit word.

## 3. Rules you must not break

**Git and builds**
- Work on a session branch. **Merge to `main` only when he says "مرج"** (or asks for a build): every push to
  `main` builds and publishes an APK.
- Docs-only commits to `main` must carry `[skip ci]`.
- Never commit `pubspec.lock` (put it in `.git/info/exclude`).
- The repo is public but **all rights reserved** (`LICENSE`): never add an open-source licence without asking.

**Signing and APK**
- Never change the signing key: `tool/signing/mahbousa.keystore`, cert SHA-256 starts `64:1F:21:BC`.
- Never build a fat or non-split APK. It stays `--split-per-abi --target-platform android-arm64`, so that
  versionCode = 2000 + run number keeps updating installed apps.

**Fairness and content**
- Never bias the dice. The computer and the curses never touch dice randomness.
- Original art and voices only: no real people's likeness or voices, no copyrighted characters.
  Third-party assets must be CC0 or MIT, with the licence noted in the assets table below.
- شيطان العتمة is **secret**: he appears only in story chapter 8 (no home laugh, no quick-match card until beaten
  or test mode, no cutscene before abyss_3's red eyes).

**Story design**
- Every villain curse **hinders the hero** and must **never copy a hero ability**:
  - patience = reroll
  - calculation = ±1 on a die
  - daring = pick a die
  - luck = a double

**Architecture**
- The architecture rules in §8 hold: pure-Dart domain, MVVM, DI at the root.
- Keep `flutter analyze` at 0 issues and all tests green (CI refuses to build otherwise).

**Rules changes**
- Any change to the game rules: update `test/engine_test.dart` **and** retrain the net from the current weights
  (§6), or the AI plays the old game.

## 4. Saving tokens: use light agents when it fits

The owner asked for this; it is standing.

**Give to a cheaper model (Agent tool) when there is one clear right answer:**
- `model: haiku`: searches, finding unused files or code, running analyze/test/format and reporting,
  checking CI runs and releases, simple doc edits.
- `model: sonnet`: routine code edits with an exact spec that tests cover.

**Keep on the main model:** anything the owner sees or hears (feel, animation, art and voice review), game rules,
the AI, architecture, and story or character writing.

**Gemini (free, key injected by the proxy):** only where it has proved good: TTS and transcription in
`tool/make_voices_gemini.py`.

**Never ship lower quality to save tokens:**
- Review cheap work before committing: the diff, analyze, tests, or a look at the pictures.
- Redo it yourself if it is not good enough.

**Other savings:**
- Run long jobs (training, benches, art and voice generation, CI waits) in the background.
- Report briefly. Don't poll.

**Skills (standing rule from the owner):**
- Before a task in a new area (Blender, 3D, video, a new tool), look for a ready skill: `npx skills find <query>`
  or https://skills.sh/ (the find-skills skill, vercel-labs/skills).
- Install only well-known, strong ones: official sources (anthropics, vercel-labs, microsoft) or 1K+ installs
  and a source repo with 100+ stars. Read its SKILL.md before using it. Skip anything below that bar.
- In the cloud run it as `NODE_USE_ENV_PROXY=1 npx -y skills find <query>`: Node's fetch ignores the proxy
  otherwise, and the CLI hides the error as "No skills found". `skills.sh` is allowed in the "mahbousa"
  environment (`www.skills.sh` is only telemetry). If it still fails, say so and carry on without it.

## 5. Game rules (house rules: do not change without asking)

**Board play**
- **No hitting.** Landing on a lone opponent checker **pins** it until the pinner leaves.
- A point with 2 or more checkers, **or a lone checker that is pinning**, cannot be landed on.
- You must use as many dice as possible. If only one die can be used, it must be the larger.
- **No undo and no confirm** in any mode. Moves are final and the turn passes automatically.
  A forced turn auto-plays (except when a dice ability is ready).

**Scoring and matches**
- **Khashab (خشب):** pinning the opponent's last checker on its start point is an instant win worth **5 points**.
- **Mars (مارس):** bearing off all 15 before the opponent bears off any is worth **2 points**. A normal win is 1.
- Matches go to 3, 5 or 7 points (default 5).
- The first game starts with an opening roll; after that the **winner starts**.

**Menus**
- Home: [كمّل القصة if the story is started and not finished, with a bronze medallion of the waiting resident;
  empty for شيطان العتمة] + العب + settings + achievements (the rules live in settings). The title stays fixed;
  only the items scroll.
- **Home candles = the house's residents:** the room's 7 white candles go out one per resident beaten in the
  current story (`StoryRepository.candlesOut`; the red one, the secret, never goes out). New ones go out in front of
  the player when the home shows (`candlesSeen`, saved), with smoke left behind; a new story relights them.
  Patches `assets/menu/candle_out_<i>.webp` laid over the picture in `menu_scene.dart`.
- العب opens the mode screen:
  - the story card is the biggest (door creak; if started: continue or new story, new asks to confirm);
  - then the smaller cards "ضد لاعب تاني" (same phone; online locked as "قريبًا") and "مباراة سريعة".

**Quick match**
- Classic rules, no story extras.
- **روبو** (`robot`, a cheeky robot) plays at the hardest level on the shami board.
- Any story villain the player has beaten plays at the story level, on his board, **with his curse** and the
  hero's ability. These games are not recorded as story progress.
- Unbeaten villains are locked and hidden ('؟؟؟', no face, no name) so the story is not spoiled. A villain beaten
  once stays open, even after a new story (`StoryRepository.beaten`). شيطان العتمة has no card until beaten.
- **Hidden test mode:** 7 quick taps on the home title "المحبوسة" toggle `StoryRepository.testUnlock`: every room in
  the story (the story opens straight on the rooms screen) and every quick-match villain, شيطان العتمة included.

**Saving and resign**
- No match is saved. Leaving mid-match asks first, and the match is lost.
- In-game layout: the board stands on a realistic floor picture of its room (`BoardTheme.backdrop`); a narrow side
  panel on the right (no box) holds two bronze medallion portraits (the score is a coin on the ring); between them
  the pause button (top) and the ability button (bottom, same size), with the charge bar beside them on the right
  running the full height between the portraits. The roll button sits between the board and the panel (back on the tray when
  there is no room, e.g. tablets).
- In-game header: one pause button (it stops the computer and the clock) plus the ability bar. The pause menu has:
  continue, resign the game, restart the match (scores reset), settings and exit. A resign costs 1 point, or 2 if the
  net gives the opponent P(mars or khashab) >= 0.5 (`resignPoints`). In two-player mode the side to play resigns.
- Resign offer (against the computer only): from the net's probabilities. It is offered at P(win) >= 0.92, but
  not if P(khashab) > 0.1, and asks for 2 points if P(mars) >= 0.6.

## 6. Story mode "البيت"

Spec: `docs/superpowers/specs/2026-12-02-story-mode-design.md` (its villain table is current).

**Chapters** (the order follows the house's geography):

| # | Chapter id | Room | Villain (id) | Curse | Match to |
|---|---|---|---|---|---|
| 1 | diwan | الديوان | الخيال (khayal) | none; tutorial notices | 1 |
| 2 | kitchen | المطبخ | الغولة (ghoula) | **hunger** | 2 |
| 3 | garden | الحديقة | النبّاش (nabbash) | **steal** | 2 |
| 4 | clockroom | غرفة الساعة | أبو الوقت (abulwaqt) | **clock** | 2 |
| 5 | locked | العلّية | ساحرة العناكب (ankabut) | **web** | 3 |
| 6 | roof | السطح | المارد (mared) | **jar** | 3 |
| 7 | cellar | القبو | شيخ الشموع (shumu) | **fire** | 3 |
| 8 | abyss | تحت البيت | شيطان العتمة (shaitan, secret) | **collapse** + **chains** | 3 |

**Level:** the player picks it before the story (`difficulty.dart`, saved in StoryRepository, cleared by a new
story): ابن حارة (easy), لعّيب قهوة (medium), شيخ الطاولة (hard). Every villain plays at that level. Settings can
change it any time, even mid-match (`GameViewModel.level` reads the story level live); going easier shows a mocking
line, going harder a challenge (`levelTaunt`, feminine for yasmin), with the villain's face.

**Achievements** (15, `lib/domain/achievements/`, `AchievementsRepository`; they survive a new story): story progress
(first chapter, four chapters, the end, all on hard, all 3 stars), khashab, mars, 5 khashab wins, 3 pinned at once,
a game never pinned, a comeback from 2 behind, beat روبو, beat الغولة with nothing eaten, beat أبو الوقت with no timeout,
a two-player match. Villain ones hide their text until that villain is beaten. `AchievementTracker` watches the
match; a gold toast shows in game.

The house goes ground floor → up to the roof → down to the cellar and under the house.

**Curses** (code in `lib/domain/story/`, wired in `game_view_model.dart`):
- **hunger:** a hero checker pinned for 5 of her turns is eaten and goes back onto the hero's farthest checker,
  only if that sets it back 6 or more pips. At most 2 a game. The countdown shows only when eating would hurt.
- **steal:** on every hero double the hero plays 3 moves. A hand from the soil steals the 4th die
  (`BoardDicePainter.steal`), and the villain plays that move with his own checkers (best by the net) before he
  rolls.
- **clock:** 10 s per move (15 s for the first move of a turn); a random move is played when time runs out.
- **web:** 2 webs on empty points of the hero's middle path; the hero cannot land there. They are re-spun every
  3 villain turns (`webView` gives the hero a board with the webs closed).
- **jar:** every 3 of his turns the genie locks the hero stack that hurts most (by the net) for 2 hero turns.
  It cannot move and nothing lands on it (`jarView`, works like the web). Never a stack of more than 5
  (`jarMaxStack`, so never the start stack); with none to lock he tries again next turn.
- **Cellar candles** (the shumu board, story or quick match, `cellar_candles.dart`): the board and side panel start
  dark with the 3 candles painted in the board's corners unlit; a match is struck and lights them one by one
  (bottom-left, top-left, top-right; each opens a pool of light), then the dark lifts. They burn all match (the flames
  rise past the board's top edge). There are no candles on the bar (the owner rejected them).
- **Candle flames** (`drawCandleFlame` in `cellar_art.dart`): the straight flame picture drawn on a mesh that bends
  and sways continuously (`drawVertices`), plus a faint wild flame that comes and goes. No picture swapping (it
  looked choppy).
- **fire** (الحريق): after 2 of his turns a lit candle drops on an empty point of the hero's middle path (picked
  like the collapse target) and catches fire. At the end of each of his turns the fire moves one point towards the
  hero's rear, leaving embers behind for a turn; it jumps a lone checker and dies on a stack, a pin or the hero's
  start, then a new candle falls 2 of his turns later. No one lands on the fire or embers (`pitView` with
  `GameViewModel.blocked`). `fire.dart`, `fire_overlay.dart` (each point's heat eases to its target, so catching,
  moving and dying share one smooth calculation).
- **collapse:** every 5 of the demon's turns his bone fist (`assets/boards/demon_fist.webp`, the owner's Gemini
  picture, cut by `tool/fist/make_fist.py`) bursts from smoke and smashes an empty point in the hero's middle path
  (the one most of his checkers can reach; never a quarter corner, hero-relative 6/11/12/17, which made it too
  hard). The triangle shatters into a pit with fire burning inside for the rest of the game (the fire runs on a
  continuous clock, so it never jumps at a loop); neither player can land there (`pitView`, the AI plays on it
  too). At most 3 pits. `collapse_overlay.dart`.
- **chains:** whenever the demon pins, iron chains bind the hero checkers on the two points beside the pin for the
  hero's next turn: they cannot move and nothing lands on them (`chainView`). `abyss_chains_overlay.dart`.
- Every pin in the game is drawn with the same chain art (`chain_art.dart`, tile `assets/boards/abyss_chain.webp`).

**Heroes:** each hero's ability is a **charge meter**: empty at the start of each game, +1 per pip moved, +20 per
pin, full at 100; use it and it refills. There are no hints and no use counts.

| Hero (id) | Ability | Effect |
|---|---|---|
| الحجّي (hajji) | patience | reroll the dice |
| أبو فهد (fahad) | calculation | ±1 on one die |
| نمر (nimer) | daring | pick one die's number |
| ياسمين (yasmin) | luck | the roll is a double |

**Flow:** hero picker → cutscene (`scenes.dart`; old pictures reused in the new order via `_mixed`) → chapter intro
(big portrait) → duel → stars (3 = a mars or khashab game, 2 = margin of 2 or more, 1 = a win) → next chapter.
Story duels are not saved.

## 7. The AI (neural net)

**Model**
- File: `lib/domain/game/net.dart`.
- Input: 348 features. The board from the mover's side (per point: own and opponent counts, pins), off and home
  flags, pips, plus expert inputs: pin safety (safe or lone pinner) per point, and how exposed lone checkers are to
  the next roll (any, deep, the mother point = khashab risk).
- Network: 128 tanh units, then a 6-way softmax over win 1/2/5 and lose 1/2/5. Moves are chosen by **equity in
  points**, so it goes for khashab and mars.

**Levels**
- `chooseTurn` in `ai.dart`: **easy** = net 1-ply with noise 0.3 (`easyNoise`; medium wins ~75%);
  **medium** = net 1-ply; **hard** = net plus every opponent reply (21 rolls) on the
  top 5 moves.
- Curses use `jarTarget` (jar).

**Weights**
- `tool/nn/net.bin`, exported to `lib/domain/game/net_weights.dart` (base64, decoded once per isolate) by
  `dart run tool/nn_export.dart`.
- `tool/nn/v2_latest.bin` is the last training state (804k games, not exported).

**Training and benchmarking**
- Compile for speed with `dart compile exe tool/td_train.dart -o <scratch>/td_train`, then run
  `td_train <folder>/net.bin <games> --lr=0.005` from an ignored folder (`tool/nn/live*/`). It resumes from the
  file and saves every 5 minutes.
- Speed: about 50 games/s on 4 cores. Background jobs here die after 2 hours, so just restart (it resumes).
- Learning rates: lr 0.05 plateaued; 0.01 and then 0.005 worked.
- Weights from fewer inputs carry over (new inputs start at 0).
- Bench: `tool/nn_bench.dart <net.bin> <pairs> <other.bin> [plies] [breadth]`. It uses mirrored dice and reports
  wins and points.

## 8. Technology

**App:**
- Flutter (Dart 3, stable).
- Packages: `provider` (DI), `audioplayers`, `shared_preferences`, `material_ui` (Material widgets: Flutter
  deprecated `package:flutter/material.dart`), `flutter_lints`.
- Fonts: Aref Ruqaa and Amiri (SIL OFL), IM Fell English for English, New Rocker for the English logo (SIL OFL).

**Architecture** (Flutter's official MVVM + Repository, docs.flutter.dev/app-architecture):
- **domain/**: pure Dart game (rules, AI, story curses) plus data-only models. **No Flutter imports.**
- **data/services/**: plugins behind interfaces (`KeyValueStore`, `AudioEngine`).
- **data/repositories/**: the single source of truth (Settings, Lines, Audio, Story).
- **ui/features/<feature>/**: `views/`, `view_models/` (`ChangeNotifier`, no widget imports), `widgets/`.
  **ui/core/**: shared theme and widgets.
- DI: `provider` at the root (`AppDependencies` in app.dart). Screens get repositories with `context.read`.
  **No static mutable state.**
- New persistent data = a repository over `KeyValueStore`. A new plugin = a service behind an interface.
- **Languages:** Arabic is the default; English from settings. Text language (`SettingsRepository.textLang`, key
  `text_lang`) is separate from the voice language (`SettingsRepository.voiceLang`, key `voice_lang`; it follows the
  text language until set). English clips live in `assets/voices_en/`; a line with no English clip plays its Arabic
  clip (`AudioRepository.englishClipsIn` reads the asset manifest). Laughs stay in `assets/voices/`. No ARB: pairs in code. Domain uses `Lang` / `Txt(ar, en)` /
  `lang.t(ar, en)` (`lib/domain/i18n/lang.dart`); widgets use `context.lang` (watch) / `context.langNow` (read) from
  `ui/core/lang.dart`. Lines have `text_en` in `lines.json`. `Directionality` follows the text language; the game
  screen's row stays RTL so the side panel stays on the right. Tests default to Arabic (`TestApp.create(lang:)`);
  `test/lang_test.dart` checks every text has English.
- Lints in `analysis_options.yaml` (strict casts, package imports...). Format with `dart format lib test tool`
  (page width 100).

**Asset tools** (Python 3 in `tool/`):
- Pillow, numpy, scipy, ffmpeg.

**AI services** (keys are injected by the proxy; never handle real keys):
- Cloudflare Workers AI, `@cf/black-forest-labs/flux-2-klein-4b` (FLUX.2 [klein], **Apache 2.0**), for all art.
  Account `582e57612fc463fc42193ffb080d00a3` (not a secret), header `Authorization: Bearer proxy-injected`.
  Free tier: 10k neurons in a rolling 24-hour window. Code 3030 = safety filter; the scripts retry with new seeds.
- Gemini: TTS (voices) plus a flash model for transcription. There is no free image quota.

**Sounds:** Kenney Casino and RPG Audio, OpenGameArt CC0 (laughs, "Teleport Spell"); synthesized fallbacks.

**CI:** GitHub Actions (`.github/workflows/build-apk.yml`) runs on every push to `main`:
1. `flutter analyze` and `flutter test` (a failure stops the build);
2. fetches the CC0 sounds and fills any missing voices (edge-tts / Piper);
3. `flutter create` + `android_overlay/` (icon);
4. builds a signed arm64 split APK;
5. publishes a release and deletes the older ones. The release is professional and always the same shape:
   version `<major.minor from pubspec>.<run number>` (e.g. 1.0.49, also the app's versionName), tag `v1.0.49`,
   name `Mahbousa v1.0.49`, notes = "What's new" (every commit subject since the previous release, `[skip ci]`
   stripped) + install lines in English and Arabic + a compare link. So **commit subjects are release notes**:
   write them clear and user-facing. Bump major.minor in `pubspec.yaml` only for a big release.

If Maven Central answers 429, rerun the failed jobs.

**Signing:**
- CI copies `tool/signing/mahbousa.keystore` into `~/.android/debug.keystore` (PKCS12, alias `androiddebugkey`,
  password `android`). The repo is public; the owner chose this knowingly.
- The secret `MAHBOUSA_KEYSTORE` (base64), if ever set, takes priority.
- For the Play Store, use Play App Signing.

## 9. Code map

```
lib/
  main.dart / app.dart           bootstrap (services, repositories) / MaterialApp, providers, lifecycle
  domain/game/engine.dart        rules: BoardState, moves, pins, bear-off, results, allTurns, TurnRules (optional dice list)
  domain/game/net.dart           the net: encoding, forward pass, netChoose, replyEquity
  domain/game/net_weights.dart   generated weights (do not edit)
  domain/game/ai.dart            AiLevel, chooseTurn (net), turnValue, aiNet
  domain/game/ai_player.dart     AiPlayer: IsolateAiPlayer (app), InlineAiPlayer (tests): choose, adviseResign, jarTarget
  domain/game/resign.dart        resign advice from the net's outcome probabilities
  domain/game/dice_names.dart    roll names (شيش بيش...)
  domain/story/                  chapter (Curse, Chapter, chapters), ability, hunger, web, jar, fire,
                                 collapse, abyss_chains,
                                 scenes, stars, story_context
  domain/achievements/           Achievement enum, storyAchievements, AchievementTracker
  domain/models/                 character.dart (roster; old save ids mapped), voice_line.dart
  data/services/                 key_value_store.dart, audio_engine.dart (two players crossfading music loops)
  data/repositories/             settings, lines, audio (Sound enum, music), story (hero, level, stars, losses, hard wins),
                                 achievements
  ui/core/theme/                 board_theme.dart (themes incl. each villain's board), menu_theme.dart, spacing.dart (Sp tokens)
  ui/core/theme/bronze.dart      the bronze ring (in-game medallions, buttons, card frames)
  ui/core/widgets/               avatar.dart (avatarAsset, cardAsset), menu_item.dart, menu_header.dart,
                                 portrait_card.dart (character cards: hero picker, house rooms, quick match)
  ui/features/home/              title screen, widgets/menu_scene.dart (room picture, candles, dust)
  ui/features/play/              PlayScreen (modes), TwoPlayerScreen, QuickMatchScreen; PlayViewModel
  ui/features/setup/             theme and character pickers
  ui/features/settings/          audio, story level (with taunts), rules button
  ui/features/achievements/      achievements grid
  ui/features/story/             story_flow.dart, StoryScreen, CutsceneScreen, ChapterIntroScreen; StoryViewModel
  ui/features/game/
    view_models/game_view_model.dart  match flow, dice, taps, AI turns, scoring, curses, ability charge, resign,
                                      GameEvent stream (dice, move, eaten, say, abilityReady, turnEnd, result)
    views/game_screen.dart            board area; events -> sounds, haptics, animations, speech bubbles
                                      (pin lines are said at turnEnd, only if the pin still holds)
    widgets/                          story_hud, side_panel, game_hud, result_overlay, slap_hand, candle_flicker,
                                      speech_bubble, action_button, game_colors, pause_menu
    widgets/board/                    board_geometry, board_background, checker_sprites, board_painter (checkers,
                                      trails, flight, sparks, chains, jar, hunger marks), web_overlay (webs
                                      spun by a spider), cellar_art (cellar pictures, flame/fire
                                      cycling), cellar_candles (match lighting the board's
                                      painted candles), fire_overlay (falling candle, moving fire), dice
                                      (incl. the steal animation),
                                      chain_art (pin chains), abyss_chains_overlay, collapse_overlay
                                      (fist, shattering triangle, pits)
test/                            engine, AI, story curses/flow/progress/VM, repositories, widget flows (test/helpers/harness.dart)
tool/                            asset generators (below), td_train.dart, nn_bench.dart, nn_export.dart, nn/ (weights + logs)
docs/                            handoff.md (state), superpowers/specs/ (architecture, menu, story), character-concepts/
```

Board indexing: absolute points 0..23. White starts on 23 and moves to 0 (home 0..5); black starts on 0 and moves
to 23 (home 18..23). `relOf` and `absOf` convert to player-relative points.

## 10. Assets pipeline

| Asset | Source | How |
|---|---|---|
| `assets/avatars/<id>_<mood>.webp` (13 characters x 6 moods: neutral, happy, laugh, shocked, angry, sad) | FLUX.2 [klein] 4B (Apache 2.0); original characters | `python3 tool/make_boss_art.py <id> [--moods ...] [--force]`. Prompts in `tool/boss_art.json`: `group` (style: villain default, `human`, `demon`), `text`, `keep` (added to every edit, e.g. nabbash's hidden face, shaitan's bare skull), and per-character `moods`. One base per character (`tool/boss_art/<id>_base.jpg`, committed), then 5 expression edits of it. 640x480. Exit 3 = quota used up. |
| `assets/boards/{shami,shaitan}_*` | the owner's Gemini pictures (`tool/boards/*_src.jpg`) | `python3 tool/make_board.py` (shami: cut into pieces and laid on the exact `BoardGeometry`; shaitan and the owner's villain boards: whole pictures stretched piecewise onto it by the anchors in `PICTURES`; wide ~1.62 and tall ~1.33) and `python3 tool/make_checkers.py` (256 px sprites with alpha). The shaitan board (2026-12-11): charred wood, bone and blood-red points, chains on the bar and frame, horned skulls at the corners; its checkers are bone and obsidian with a horned skull. |
| `assets/boards/<villain>_{wide,tall}.webp`, `..._checker_{light,dark}.webp` | FLUX.2 material pictures | `python3 tool/make_board_sources.py <id>` (prompts in `tool/board_sources.json`; the model cannot draw clean triangles), then `make_board.py <id>` and `make_checkers.py <id> [--thresh=N]` (raise N if a drop shadow is caught). |
| `assets/story/<key>.webp` (cutscenes, 1600x900) | FLUX.2 | `python3 tool/make_story_scenes.py [key ...] [--force]`, prompts in `tool/story_scenes.json`. The final boss stays secret (only abyss_3: two red eyes). |
| `assets/story/intro_<id>.webp` (1200x1200) | FLUX.2 edits of each base picture | `python3 tool/make_story_scenes.py --data tool/intro_art.json [key]`. |
| `assets/cards/card_<id>.webp` (900x1200, heroes and robot; villains' cards use `intro_<id>`) | FLUX.2 edits of each base picture | `python3 tool/make_story_scenes.py --data tool/hero_card_art.json [key]`. Character cards (`PortraitCard`): picture on top fading into a dark text band, bronze frame; locked = no face, no name. |
| `assets/backdrops/<board image>.webp` (the floor under each picture board, 1600x900) | FLUX.2 | `python3 tool/make_story_scenes.py --data tool/backdrop_art.json [key ...] [--force]` (top-down floor, no objects). |
| `assets/menu/card_*.webp` | FLUX.2 (two_player uses hajji's and nimer's bases as references) | `python3 tool/make_story_scenes.py --data tool/menu_art.json`. |
| `assets/menu/room_scene.webp` | the owner's picture (7 white candles + 1 red for the secret boss) | WebP q88; flames and dust in `menu_scene.dart`. |
| `assets/menu/candle_out_<i>.webp` (the white candles put out) | cut from `room_scene.webp`: flame filled from the wall, dark wick, cooled wax (scipy) | `python3 tool/menu/make_candles_out.py` (rerun if the room picture changes). |
| `assets/fonts/` | Aref Ruqaa, Amiri, IM Fell English, New Rocker (English logo only, `MenuText.logoStyle`) (SIL OFL 1.1, licences next to them) | Google Fonts. `python3 tool/make_arabic_fonts.py` makes Arabic-only subsets (`*Arabic-Bold.ttf`, no Latin letters) used as primary families, with IM Fell as `fontFamilyFallback`, so English draws in IM Fell and Arabic metrics stay the same. |
| `assets/data/lines.json` | all character lines + voice settings (`characters.<id>.gemini`: voice + acting style) | edit by hand; Dart shows `text`. A line that addresses the opponent has two forms: `"to": "m"` and `<id>_f` with `"to": "f"`, used when the opponent is a girl (`Character.female`: yasmin, ghoula, ankabut). |
| `assets/voices/<line id>.ogg` | Gemini TTS (vorbis 32 kHz) | `python3 tool/make_voices_gemini.py <character>` (one request reads all of a character's lines; the audio is cut at pauses, transcribed and matched; nothing is written unless every line matches) or `--redo <line ids>`. Trim long tails with ffmpeg. Free quota is a few requests a day. A new event needs a mood in `EVENT_MOOD`. CI fills missing lines with edge-tts (unofficial; avoid relying on it for a store release). |
| `assets/voices_en/<line id>.ogg` | Gemini TTS from `text_en` (light Levantine accent) | `python3 tool/make_voices_gemini.py --lang en <character>` or `--lang en --redo <ids>`. Pieces are transcribed one request each (batched transcription put transcripts on the wrong clips). **Always verify** with `python3 tool/check_voices.py [--lang en|ar] [ids]`: one transcription per clip, cached in `tool/voices_raw/check-<lang>.json`; prints BAD lines and a redo command (Khashab / Shesh Besh are often misheard: listen before redoing). |
| `assets/sounds/*.wav` | synthesized (`tool/make_sounds.py`); CI replaces dice/move/bearoff/door with Kenney (CC0) and `ready` with "Teleport Spell" (OpenGameArt CC0); `pin.wav` is `chain_03.ogg` from "80 CC0 RPG SFX" by rubberduck (https://opengameart.org/content/80-cc0-rpg-sfx, CC0), pitched down 0.82x, EQ, trimmed, faded, limited; `match`, `ignite`, `fire` (the cellar) are synthesized; `smash.wav` (demon fist) layers Kenney Impact Sounds `impactPunch_heavy_000` + `impactWood_heavy_002` (https://kenney.nl/assets/impact-sounds, CC0) with `wood_hit_01`, `wood_breaking_02`, `wood_breaking_01`, `wood_falling_01` from "100 CC0 metal and wood SFX" by rubberduck (https://opengameart.org/content/100-cc0-metal-and-wood-sfx, CC0) | `tool/use_real_sounds.py`; `python3 tool/make_sounds.py assets/sounds [names...]`. |
| `assets/music/story_<chapter id>.ogg`, `bg.ogg` | original synthesized loops (maqam colours; the garden has shovel strikes; the abyss is the action one: 135 bpm maqsum + toms, pumping Hijaz bass, staccato strings, brass stabs, mids kept present for phone speakers and highs soft) | `python3 tool/make_story_music.py [chapter ...]`, `python3 tool/make_music.py assets/music/bg.ogg`. |
| `assets/boards/cellar_{candle,flame,fire}_*.webp` (the falling candle, candle flames, burning-point fire) | the owner's Gemini pictures (`tool/cellar/*_src.jpg`): candles cut from flat green, flames and fire on black (drawn additively, cycled for motion in `cellar_art.dart`) | `python3 tool/cellar/make_cellar_art.py` (prints the wick and flame-base anchors used in `cellar_art.dart`). |
| `marketing/intro_{ar,en}.mp4` (intro film "التلفون", 71 s, 1280x720; **not in the app**, for marketing only) | the owner's TAAFT clips from our character pictures; our voices (Gemini TTS, game prompts), burnt subtitles, score on VSCO-2-CE samples (**CC0 1.0**), Kenney/OpenGameArt CC0 SFX | `tool/intro/` (README there: shots, lip sync, `make_intro_music.py`, `assemble.py --music`). |
| `android_overlay/.../mipmap-*` | the owner's Gemini picture `tool/icon/icon_src.jpg` (skeletal hand from smoke gripping a checker) | `python3 tool/make_icon.py [--preview out.png]` (Pillow): adaptive background + Android 13 monochrome (silhouette cut from the art) + legacy. |

## 11. Run, check, build

```bash
flutter create . --project-name mahbousa --platforms android   # android/ is generated, not committed
flutter pub get
flutter analyze && flutter test
flutter build apk --release --split-per-abi --target-platform android-arm64
```

- Latest APK: https://github.com/MustafaTalb/mahbousa/releases/latest/download/mahbousa.apk
- Look at what you draw: a throwaway widget test that paints into a `RepaintBoundary` or `PictureRecorder` and
  writes a PNG. For animations, pump many 16 ms frames (one long pump is a single frame). Delete the test after.
- Look at generated art before committing (contact sheets). Check voice clip lengths and silences with ffprobe and
  ffmpeg `silencedetect`.

## 12. Conventions

- Menus follow the horror style in `docs/superpowers/specs/2026-12-01-horror-menu-design.md`: dark text menus,
  no cartoon look, spacing only from `Sp`.
- **One design language** (owner-approved, from the frontend-design skill pass): **bronze is the only accent**
  (`ui/core/theme/bronze.dart`, the same ring as the in-game medallions); red only for danger (exit, resign) and
  big titles; gold only for rewards (stars, achievements). Buttons are `MenuButton` / `menuButtonStyle`
  (main = dark red with a bronze edge, normal, danger), choices are `ChoiceTile`, character cards are
  `PortraitCard`, dialogs take the theme (`mahbousaTheme()` in `controls.dart`: Amiri, bronze switch/slider/
  dialog frame). No bright yellow, no cyan, no arrows in button text.
- **Pictures must show instantly:** every menu picture goes through `ui/core/images.dart` (`cardImage`,
  `menuCardImage`, `precacheFull`) and is preloaded before its screen opens; keep the preloaded total well under
  the 300 MB cache (no preloading every avatar mood or every board).
- UI strings are Levantine Arabic. The app is wrapped in `Directionality(rtl)`; custom painters use physical
  coordinates.
- Comments in Dart may be Arabic (as in the code base). Commit messages are in English.

## 13. What we built (short history)

- **Base game:** rules engine, khashab and mars, menus in horror style, Damascene and demon boards, characters,
  voices, sounds, CI with a stable signing key.
- **Story mode:** 8 chapters with curses, hero abilities as charge meters (hints removed), cutscenes, intro
  portraits, per-room music, stars, quick match against beaten villains (hidden until beaten).
- **2026-12-04/05 AI:** the hand-tuned AI could not be improved. A TD(lambda) neural net replaced it
  (71% / 3.4x points against it); the old AI code was deleted, and the easy level was removed earlier.
- **2026-12-05 owner review:**
  - house reordered by geography;
  - curses reworked so none copies a hero ability (mared: jar; the gambler replaced by النبّاش with steal);
  - darkness follows the villain and creeps in;
  - hunger fixed;
  - pin lines only for pins that hold;
  - resign judged by the net;
  - steal animation;
  - code cleanup.
