# Handoff for the next session

Read `CLAUDE.md` first (the game, the rules you must not break, tech, architecture, pipelines). This file is the
current state and how to start.

## State (2026-12-07 evening)

- `main` = everything (merged from `ccr-683a761b-2r7582`): pause menu, story levels (picked before the story,
  changeable in settings with taunts), achievements on the home screen (rules moved to settings), quick match locked
  until a villain is beaten (stays open across stories), hidden test mode (7 taps on the home title), feminine lines
  for talking to a girl, new boards (nabbash, abulwaqt), re-recorded genie lines.
- Tests: 128 passing; `flutter analyze` 0 issues.

## Next

- **Candle Sheikh (2026-12-10):** darkness removed. New curse **fire** (a dropped candle sets a point on fire that walks towards
  the hero's rear; the candle-on-the-meter curse was dropped by the owner), plus the board's own painted corner candles, unlit at the start and lit by a match (the bar candles were rejected and removed 2026-12-11); flames are a mesh-warped picture, smooth (the picture swapping looked choppy). On the branch, waiting for the owner's review and "مرج".
- **Intro film (2026-12-09):** finished and kept for marketing only, in `marketing/intro_{ar,en}.mp4` (not bundled:
  the owner did not want the APK to grow). It was wired into the app once (first launch + settings replay with
  `video_player`) and then reverted. Tools: `tool/intro/`.
- **English (2026-12-07):** all texts done (Arabic is the default, English from settings). Voice language in settings (follows the text language
  until set). **English voices: 247 of 346 clips verified** (`tool/check_voices.py`); the rest were removed (the old
  batched transcription had put many clips on the wrong lines) and play in Arabic until redone. Redo them when the
  Gemini quota resets, then run `tool/check_voices.py` on them:
  `python3 tool/make_voices_gemini.py --lang en --redo hajji_gloat_3 hajji_gloat_3_f hajji_win_2 fahad_gloat_3 nimer_pinned_1 nimer_pinned_2_f nimer_gloat_1 nimer_khashab_win_1 nimer_double_1 nimer_win_1 nimer_lose_2 shaitan_pinned_3 shaitan_gloat_3 shaitan_win_1 shaitan_lose_1 shaitan_lose_2 khayal_khashab_win_1 khayal_double_1 ghoula_khashab_win_1 mared_pinned_1 mared_pinned_1_f mared_gloat_2_f mared_khashab_win_1 mared_khashab_lose_1 abulwaqt_gloat_1 abulwaqt_gloat_2 abulwaqt_win_1 abulwaqt_lose_1 abulwaqt_lose_1_f nabbash_khashab_win_1 nabbash_khashab_lose_1 nabbash_sheshbesh_1 nimer_ability_1 nimer_ability_2 ghoula_eat_1 abulwaqt_intro_1 robot_intro_1 hajji_pinned_deep_2 hajji_pinned_light_1 hajji_gloat_deep_1 hajji_gloat_deep_1_f hajji_gloat_deep_2 hajji_gloat_light_1 hajji_forced_release_1 hajji_freed_1 hajji_double_11 hajji_double_6_1 hajji_sheshbesh_1 fahad_sheshbesh_1 nimer_pinned_deep_2 nimer_forced_release_1 nimer_freed_1 nimer_double_11 nimer_sheshbesh_1 shaitan_pinned_light_1 shaitan_gloat_deep_2 shaitan_gloat_deep_2_f shaitan_gloat_light_1 shaitan_gloat_light_1_f shaitan_double_11 shaitan_double_6_1 shaitan_sheshbesh_1 shaitan_collapse_1 shaitan_collapse_2 shaitan_collapse_3 shaitan_collapse_3_f shaitan_chains_1 shaitan_chains_2 shaitan_chains_2_f khayal_freed_1 khayal_sheshbesh_1 ghoula_gloat_deep_1 ghoula_forced_release_1 ghoula_freed_1 ghoula_double_6_1 ghoula_sheshbesh_1 shumu_sheshbesh_1 mared_forced_release_1 mared_sheshbesh_1 abulwaqt_pinned_deep_1 abulwaqt_gloat_light_1 abulwaqt_forced_release_1 yasmin_gloat_1 yasmin_gloat_2 yasmin_gloat_3 yasmin_sheshbesh_1 yasmin_win_1 yasmin_pinned_deep_1 yasmin_pinned_light_1 ankabut_web_1_f ankabut_pinned_1_f ankabut_gloat_2 ankabut_pinned_light_1 ankabut_gloat_deep_1 ankabut_gloat_light_1 ankabut_forced_release_1 ankabut_double_1 ankabut_double_6_1 ankabut_sheshbesh_1`

- **Ankabut board:** done (the owner's Gemini picture). Its web curse is now drawn by `web_overlay.dart`: wispy silk
  spun by a spider each time the webs move.
- **Voices:** all feminine lines recorded and checked by single-clip transcription (2026-12-07).
- **Shaitan curses (2026-12-07):** darkness and possession removed; new **collapse** (bone fist smashes a point
  into a pit) and **chains** (a pin binds the neighbours one turn). Pin sound = real CC0 chain recording.
  Fist impact = `Sound.smash` (CC0 wood hit + splintering). Both sounds approved by the owner.
- **Shaitan board:** not redone yet.
- **Online (idea, not built):** Cloudflare Workers + Durable Objects free plan, dart2js engine, server dice. A test
  worker `mahbousa-online` exists on the owner's account.

## First steps in a fresh container

1. Flutter is not preinstalled. Download the current stable from
   `storage.googleapis.com/flutter_infra_release/releases/releases_linux.json`, extract it to
   `/tmp/claude-0/flutter`, then:

   ```bash
   export PATH=/tmp/claude-0/flutter/bin:$PATH
   git config --global --add safe.directory '*'
   flutter pub get
   echo pubspec.lock >> .git/info/exclude
   flutter analyze && flutter test
   ```

2. Art and voices: the proxy injects the Cloudflare and Gemini keys; nothing to set up.
3. Before any long job (training, generation, CI wait), run it in the background, and keep reports short.

## Temporary (undo later)

- Nothing temporary: quick match is locked again; the owner uses the hidden test mode (7 taps on the home title).

## Waiting for the owner's feedback (ask after he plays the new build)

- **Difficulty of chapters 1-4:** medium (net 1-ply) is already stronger than the old hard AI. If too hard, make
  medium weaker without "dumb" moves, e.g. pick among near-equal moves with noise in equity, or play 2nd-best
  now and then.
- **Balance of the new curses:**
  - jar: every 3 of his turns, 2 hero turns;
  - steal: every hero double;
  - darkness range;
  - hunger: 5 turns, 6+ pips setback, max 2.
- **Sounds:** the door creak (Kenney RPG) and the ability-ready sound. CI takes the *preview* file from the
  OpenGameArt "Teleport Spell" page; replace it with the full file if it sounds cut.
- **Old saves:** whoever beat the old gambler chapter (`majlis`) must beat the garden chapter again (unlocks are by
  index; the stars were stored by chapter id).

## Ideas offered, not done

- Candles on the home screen go out one by one as chapters are won (the red one stays for the boss).
- Unreal Engine / Blender version later. The net carries over: same encoding + forward pass + weights file.
- More strength if wanted: train on from `tool/nn/v2_latest.bin` (lr 0.005), bench against `tool/nn/net.bin`
  with `tool/nn_bench.dart`, and export only if it wins clearly.
