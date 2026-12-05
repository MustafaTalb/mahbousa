# المحبوسة (Mahbousa) — Claude Code guide

Flutter game of **Tawla Mahbousa** (Levantine backgammon variant, a.k.a. Plakoto), Android-first, landscape, Arabic RTL UI.

> **In flight:** read `docs/superpowers/handoff/2026-12-03-handoff.md` (story mode built; art + voices still coming from a separate session; work on the branch, merge only when the owner asks).

## Talking to the owner (Mustafa)

- Reply in **Arabic, Levantine dialect**, short and phone-friendly. Never write progress notes or summaries in other languages (he can only read Arabic or English).
- He is a Flutter developer (back after a break), so technical terms are fine, but keep explanations short.
- He cares a lot about feel: visuals, animations, sounds, and characters. When he sends a screenshot, treat it as the spec.

## Saving tokens (owner's standing request)

- Hand mechanical work with one clear right answer to a cheaper model: the Agent tool with `model: haiku`
  (searches, finding unused files, running analyze/test/format and reporting, checking CI and releases, simple doc edits);
  `sonnet` for routine code edits with an exact spec that tests cover. Free Gemini (injected key) only where it has
  proved good: TTS and transcription in `tool/make_voices_gemini.py`.
- Keep on the main model: anything the owner sees or hears (feel, animations, art and voice review), rules and AI,
  architecture, story and character writing.
- Never ship lower quality to save tokens: review the cheap model's result (diff + analyze + tests, or a look at the
  pictures) before committing, and redo it yourself if it is not good enough.

## House rules (do not change without asking)

- No hitting: landing on a lone opponent checker **pins** it until the pinner leaves.
- A point with 2+ checkers, **or a lone checker that is pinning**, cannot be landed on.
- **Khashab (خشب)**: pinning the opponent's last checker on its start point = instant win, **5 points**.
- **Mars (مارس)**: bear off all 15 before the opponent bears off any = **2 points**. Normal win = 1.
- Menus: home = [كمّل القصة if the story is started and not finished] + العب + settings + rules; the title stays fixed (only the items scroll).
  العب -> mode screen: the story card is the biggest (door creak; if started: continue or new story, new asks to confirm), then smaller
  "ضد لاعب تاني" (same phone; online locked "قريبًا") and "مباراة سريعة".
- Quick match (مباراة سريعة) vs computer: classic rules, no story extras: **روبو** (id `robot`, a cheeky robot) at the hardest level on the classic shami board,
  or any story villain the player has beaten (his chapter's AI level, on his board, **with his curse** and the hero's ability; not recorded as story progress);
  unbeaten ones are locked and hidden (no name, no face: '؟؟؟') so the story is not spoiled.
- No match is saved: leaving mid-match asks first and the match is lost.
- شيطان العتمة is **secret**: only the final story boss (chapter 8). Never show or mention him outside that chapter (no home laugh, no quick-match card).
- Match to 3 / 5 / 7 (default 5). First game starts with an opening roll; afterwards the **winner starts**.
- Must use as many dice as possible; if only one die can be used, it must be the larger.
- **No undo and no confirm** in any mode: moves are final, the turn passes automatically.
- **Story mode "البيت"** (القصة): 8 short duels against the house's residents (the last one: شيطان العتمة, the hardest), each with its own curse (hunger, darkness,
  jar (the genie locks one hero stack for 2 turns, every 3 of his turns), clock, steal (on every hero double the hero plays 3 moves and the villain plays the 4th with his own checkers before he rolls), web; the final boss: darkness + possession); every curse hinders the hero, none copies a hero ability and a hero ability per character (patience, calculation, daring, luck) that works as a **charge meter**: empty at the start of each game, +1 per pip the hero moves, +20 per pin, full at 100 (use it, back to 0, repeat); no hints and no use counts. Curses and
  abilities exist **only** in story mode; story duels are not saved. Spec: `docs/superpowers/specs/2026-12-02-story-mode-design.md`.
  House order (geography): ground floor (diwan, kitchen, garden: النبّاش `nabbash`, a cursed gravedigger in a deep hood, his face never shown (only two eye glints), prompt in `tool/boss_art.json`), up (clockroom, attic `locked`, roof), then down (cellar, under the house `abyss`). Hunger: a pin held 5 ghoula turns sends the checker back onto the hero's farthest checker (only if 6+ pips back). Darkness covers every point from the villain's rearmost to his frontmost checker, only after his first move (lit within 1 point of the hero's).

## Run and build

```bash
flutter create . --project-name mahbousa --platforms android   # android/ is generated, not committed
flutter pub get
flutter test            # engine tests (rules, khashab, mars, bear-off, AI beats random)
flutter run             # on a USB-connected phone
flutter build apk --release
```

CI (`.github/workflows/build-apk.yml`) runs on every push to `main`: runs `flutter analyze` and `flutter test` first (a failure stops the build, no release), generates audio, copies `android_overlay/` (launcher icon) over the generated `android/`, builds the APK, and publishes a GitHub release. Then it deletes every older release and its tag (the owner wants only the latest build listed; this agent session cannot delete releases itself).

Signing: the release APK is signed with the "debug" keystore `flutter create` wires up. CI copies a fixed one into `~/.android/debug.keystore` (PKCS12, alias `androiddebugkey`, password `android`), so every build updates the installed app. It is committed at `tool/signing/mahbousa.keystore`: the owner chose this because the agent cannot set Actions secrets, knowing the repo is public. The secret `MAHBOUSA_KEYSTORE` (base64), if ever set, takes priority. Never change the key, or installed apps stop updating. Cert SHA-256 starts `64:1F:21:BC`; CI prints it after the build. For the Play Store, use Play App Signing (Google holds the app key).
The APK is arm64 only (`--split-per-abi --target-platform android-arm64`, ~21 MB; the owner dropped 32-bit phones). Keep `--split-per-abi` even with one CPU type: it makes versionCode 2000+N (N = `--build-number=${{ github.run_number }}`, so every build is higher than the last; a fixed N=1 made every build 2001 and a phone refused to install over it), above the old fat APK's N, so it updates installed apps; **never build a fat or non-split APK again** (its lower versionCode could not update them).
Latest APK: https://github.com/MustafaTalb/mahbousa/releases/latest/download/mahbousa.apk
Add `[skip ci]` to commit messages for docs-only changes.

## Architecture (Flutter's official MVVM + Repository, docs.flutter.dev/app-architecture)

- **domain/**: pure Dart game (rules, AI) + data-only models. No Flutter imports.
- **data/services/**: wrap plugins behind interfaces (`KeyValueStore`, `AudioEngine`).
- **data/repositories/**: single source of truth (`SettingsRepository`,
  `LinesRepository`, `AudioRepository`).
- **ui/features/<feature>/**: `views/` (widgets), `view_models/` (`ChangeNotifier`, no widget imports),
  `widgets/`. **ui/core/**: shared theme + widgets.
- DI: `provider` at the root (`AppDependencies` in app.dart). Screens get repositories via
  `context.read` and pass them to their view model. No static mutable state anywhere.
- New persistent data = repository over `KeyValueStore`; new plugin = service behind an interface.
- Tests use `test/helpers/harness.dart` (in-memory store, silent audio, inline AI).
- Lints: `analysis_options.yaml` (flutter_lints + strict casts, package imports, etc.); keep `flutter analyze` at 0 issues
  (CI fails otherwise). Format with `dart format lib test tool` (page width 100, set in `analysis_options.yaml`).
- Material widgets come from `package:material_ui/material_ui.dart` (Flutter deprecated `package:flutter/material.dart`).

## Code map

```
lib/
  main.dart / app.dart           bootstrap (services, repositories) / MaterialApp, providers, lifecycle
  domain/game/engine.dart        rules: BoardState, moves, pins, bear-off, results, allTurns, TurnRules
  domain/game/ai.dart            chooseTurn = neural net (medium: net 1-ply; hard: net + every opponent reply on the top 5);; turnValue (possession)
  domain/game/net.dart           the net: encoding (board + pin safety + blot/khashab exposure), forward pass, netChoose, replyEquity
  domain/game/net_weights.dart   generated weights (base64) from tool/nn/net.bin: `dart run tool/nn_export.dart`
  domain/game/ai_player.dart     AiPlayer: IsolateAiPlayer (app), InlineAiPlayer (tests); choose, adviseResign,
                                 jarTarget (story curse)
  domain/game/resign.dart        resign advice from the net's outcome probabilities: offer at P(win) >= 0.92 (not if P(khashab) > 0.1), 2 pts if P(mars) >= 0.6
  domain/story/                  chapter (Curse, Chapter, chapters), ability, hunger, darkness, web, possession, scenes,
                                 jar (jarView, jarTarget), stars, story_context
  domain/models/                 character.dart (roster, shaitan, characterById maps old imp/marid saves to shaitan, Mood, colours as ARGB ints), voice_line.dart
  data/services/                 key_value_store.dart, audio_engine.dart (music loops with two players crossfading 1.2 s;
                                 audioplayers' ReleaseMode.loop clicked on Android at every restart)
  data/repositories/             settings (audio + last board/picks), lines, audio (Sound enum, menu music),
                                 story (hero, stars and losses per chapter)
  ui/core/theme/                 board_theme.dart, menu_theme.dart, spacing.dart (Sp tokens: use them)
  ui/core/widgets/               avatar.dart, menu_item.dart, menu_header.dart
  ui/features/home/              title screen (HomeViewModel: continue-story line), widgets/menu_scene.dart
  ui/features/play/              PlayScreen (mode select: story / two players / quick match), TwoPlayerScreen, QuickMatchScreen
                                 (robot + beaten villains), widgets/mode_card.dart (ModeCard, LengthChips, showMenuDialog); PlayViewModel
  ui/features/setup/             theme + character pickers (remember last choice via SettingsRepository)
  ui/features/settings/          audio settings (SettingsViewModel)
  ui/features/story/             StoryScreen (hero picker, house rooms), ChapterIntroScreen (StoryViewModel)
  ui/features/game/
    view_models/game_view_model.dart  match flow, dice, taps (incl. 5+2=7 paths), AI turns, scoring,
                                      GameEvent for the view; no save: leaving mid-match warns that the match is lost;
                                      ability charge (abilityCharge 0..100), auto-play of a forced turn and
                                      resign offers (vs computer only), short notices instead of status text
    views/game_screen.dart            board area, events -> sounds/haptics/animations, bubbles
    widgets/                          story_hud (ability button, clock ring, pickers), side_panel (portrait cards + slap; ability button in its header, off the board),
                                      game_hud (roll dice in the tray, notice, resign offer), result_overlay, slap_hand,
                                      candle_flicker, speech_bubble, action_button, game_colors
    widgets/board/                    board_geometry, board_background (theme image, else board_background_painter;
                                      precacheBoardImages from the home screen),
                                      checker_sprites (loads theme checker images), board_painter (checkers, trails,
                                      flight, sparks, chains), dice
test/                            engine, repositories, view models, ai player, widget flows (via harness)
android_overlay/                 copied over generated android/ in CI (launcher icons)
tool/                            asset generators,
                                 td_train.dart (TD(lambda) self-play trainer, resumes), nn_bench.dart (net vs net), nn_export.dart, nn/ (weights + logs)
```

Board indexing: absolute points 0..23. White starts on 23 and moves to 0 (home 0..5); black starts on 0 and moves to 23 (home 18..23). `relOf/absOf` convert to player-relative.

## Assets pipeline

| Asset | Source | How |
|---|---|---|
| `assets/avatars/{hajji,fahad,nimer,yasmin}_*.webp` | AI art (same pipeline as the villains, `human` style group: warmer light) | `python3 tool/make_boss_art.py hajji fahad nimer yasmin`. 4 humans x 6 moods. Committed. |
| `assets/avatars/shaitan_*.webp` | AI art (`demon` style group): hooded skull demon with horns and dice, lit from below (after the owner's Gemini concept `docs/character-concepts/gemini/shaitan_gemini.jpg`) | `python3 tool/make_boss_art.py shaitan`. 1 demon x 6 moods. Committed. |
| `assets/avatars/{khayal,ghoula,shumu,mared,abulwaqt,nabbash,ankabut,robot}_*.webp` | AI art: Cloudflare Workers AI `@cf/black-forest-labs/flux-2-klein-4b` (FLUX.2 [klein] 4B, **Apache 2.0** weights: outputs free to use and publish); original characters, no real people | `python3 tool/make_boss_art.py [id ...] [--moods ...] [--force]`: prompts in `tool/boss_art.json`; one base per villain (`tool/boss_art/<id>_base.jpg`, committed: the edits need it), then 5 expression edits of that base (`input_image_0`, same character). 640x480 (4:3, the in-game cards are wide). Owner's token injected by the proxy; free tier 10k neurons/day (~105 per image, ~125 per edit); exit 3 = quota used up, rerun after 00:00 UTC (existing files are skipped). Story villains, 7 x 6 moods. Per character in the JSON: `group` (style), `keep` (added to every edit, e.g. keep the sunglasses / the bare skull), `moods` (own wording for one mood). Committed. |
| `assets/boards/{shami,shaitan}_{wide,tall}.webp` | the owner's Gemini pictures: Damascene mosaic board, demon board (`tool/boards/*_src.jpg`) | `python3 tool/make_board.py`: per board, cuts the picture into pieces (crop boxes in `shami()` / `shaitan()`), evens out the lighting, builds the frame from straight band pieces with 45-degree mitres, and lays everything out on the exact `BoardGeometry`; wide for phones (~1.62), tall for tablets (~1.33). Shami: one clean light and dark triangle re-alternated (the source does not alternate). Shaitan: fields used as they are; frame from the centre rune strip. Used by `BoardTheme.image` (first board theme, demon theme); other themes are painted. Committed. |
| `assets/boards/{shami,shaitan}_checker_{light,dark}.webp` | the owner's Gemini checker pictures (`tool/boards/*_checker_*_src.jpg`) | `python3 tool/make_checkers.py`: round 256 px sprites with alpha; `BoardTheme.checkers` + `CheckerSpritesBuilder`, drawn by `BoardPainter` in place of the painted face. Committed. |
| `assets/boards/{khayal,ghoula,shumu,mared,abulwaqt,nabbash,ankabut}_{wide,tall}.webp`, `..._checker_{light,dark}.webp` | AI material pictures (FLUX.2 [klein] 4B, Apache 2.0): frame band, field, light and dark point material, two checkers per villain (`tool/boards/<id>_*_src.jpg`) | `python3 tool/make_board_sources.py [id ...] [--parts ...] [--force]` (prompts in `tool/board_sources.json`; the model cannot draw clean triangles), then `python3 tool/make_board.py <ids>` (`villain()`: textures laid out on the exact `BoardGeometry`, outlined triangles, mitred frame) and `python3 tool/make_checkers.py <ids> [--thresh=N]` (raise N when a drop shadow is caught). Committed. |
| `assets/story/<key>.webp` (22 cutscenes) | AI art (FLUX.2 [klein] 4B, Apache 2.0) | `python3 tool/make_story_scenes.py [key ...] [--force]`, prompts in `tool/story_scenes.json`; 1600x900. The final boss stays secret (only abyss_3: two red eyes). Committed. |
| `assets/story/intro_<id>.webp` (8 villains incl. shaitan) | AI art (FLUX.2 [klein] 4B, Apache 2.0): each villain's base picture edited to a laughing square close-up | `python3 tool/make_story_scenes.py --data tool/intro_art.json` (1536 generated, saved 1200x1200). Chapter intro screen; falls back to the card avatar. Committed. |
| `assets/menu/card_{two_player,quick_match}.webp` | AI art (FLUX.2 [klein] 4B, Apache 2.0); two_player uses hajji's and nimer's base pictures as references | `python3 tool/make_story_scenes.py --data tool/menu_art.json`. Mode-screen cards (`play_screen.dart`, fallback art if missing). Committed. |
| `assets/menu/room_scene.webp` | the owner's picture (ChatGPT): an abandoned room, a table with a Damascene board, two chairs, 7 white candles (one per resident) and one red candle (hint of the secret final boss), no characters (`tool/menu/room_src.png`, 1672x941) | converted to WebP (quality 88). The home screen background (`menuRoomAsset`); `menu_scene.dart` holds its size, the white flame positions and the red candle for the flicker (red glow), plus slow moonlight dust. Committed. |
| `assets/fonts/` | Aref Ruqaa (title), Amiri (menu), SIL OFL 1.1 (license texts next to them) | from Google Fonts; menu screens only |
| `assets/data/lines.json` | single source of truth for character lines + voice settings | edit by hand; Dart shows `text`, CI speaks it |
| `assets/voices/*.ogg` | Gemini TTS (generated with the owner's free Gemini API key, which the agent sandbox injects; committed) | `python3 tool/make_voices_gemini.py [character ...]`: one TTS request per character reads all its lines (voice + acting direction in `lines.json` under `gemini`), the audio is cut at pauses, a Gemini flash model transcribes the pieces and they are matched to the lines by text; nothing is written unless every line is recognised. Free tier quotas are small (a few TTS requests a day per model): the script falls back across TTS models. After editing or adding lines, regenerate that character. CI keeps committed clips and only fills missing lines with `tool/make_voices.py` (edge-tts, Piper fallback), and makes `laugh_shaitan.ogg` from a CC0 laugh (OpenGameArt) with ffmpeg fx. |
| `assets/sounds/dice.wav, move.wav, bearoff.wav, door.wav` | replaced in CI by Kenney Casino Audio and Kenney RPG Audio (`RPGsounds_Kenney.zip`, creak + door open, slowed, room echo) (CC0) | `tool/use_real_sounds.py`; synthesized fallbacks from `tool/make_sounds.py` are committed |
| `assets/sounds/{click,pin,khashab,win,lose,slap,door,ready}.wav` | synthesized, original (ready: fallback chime; CI replaces it with "Teleport Spell" by Ogrebane, OpenGameArt, CC0, first 1.6 s, when the hero's ability is charged; door: stick-slip creak through wooden plate modes + big room reverb, for the story card) | `python3 tool/make_sounds.py assets/sounds [names...]` (only the named ones are written; the rest stay identical) |
| `android_overlay/.../mipmap-*` | original SVG art: the hooded demon from the menu, grinning, with a die (shared `tool/demon_art.py`) | `python3 tool/make_icon.py` (needs node `sharp`). Legacy + adaptive + monochrome. Committed. |
| `assets/music/story_<chapter id>.ogg` | original synthesized horror loops, one per story room (8; maqam colours, soft, low-passed, ~-24 LUFS; the final boss is a driving 120 bpm drum ostinato) | `python3 tool/make_story_music.py [chapter ...]` (numpy, scipy, ffmpeg). Played during story duels at 0.7 x music volume (`AudioRepository.setInGame(music:)`). Committed. |
| `assets/music/bg.ogg` | original synthesized dark loop (drone, Hijaz pad, soft bells, faint heartbeat, wind; 32 s, peak -6 dBFS, low-passed) | `python3 tool/make_music.py assets/music/bg.ogg` (numpy, scipy, ffmpeg) |

Voice note: the committed voices are Gemini TTS output. `edge-tts` (CI fallback for missing lines only) uses Microsoft's online read-aloud service unofficially: fine for personal use, avoid relying on it for a Play Store release.

## Conventions

- Menus follow the horror style in `docs/superpowers/specs/2026-12-01-horror-menu-design.md`: dark, text menus, no cartoon look; spacing only from `Sp`.
- UI strings are Levantine Arabic. App is wrapped in `Directionality(rtl)`; custom painters use physical coordinates.
- Keep `lib/domain` pure Dart (no Flutter imports).
- Every rules change: update `test/engine_test.dart` and retrain the net from the current weights (`tool/td_train.dart`, then `tool/nn_export.dart`).
- Avoid real people's voices/likeness and copyrighted characters; use original art and CC0/MIT assets, and note the license here.
