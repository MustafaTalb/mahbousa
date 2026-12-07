# Handoff for the next session

Read `CLAUDE.md` first (the game, the rules you must not break, tech, architecture, pipelines). This file is the
current state and how to start.

## State (2026-12-06 evening)

- `main` = everything (merged from `ccr-683a761b-2r7582`): pause menu, story levels (picked before the story,
  changeable in settings with taunts), achievements on the home screen (rules moved to settings), quick match locked
  until a villain is beaten (stays open across stories), hidden test mode (7 taps on the home title), feminine lines
  for talking to a girl, new boards (nabbash, abulwaqt), re-recorded genie lines.
- Tests: 122 passing; `flutter analyze` 0 issues.

## Next

- **English (2026-12-07):** all texts done (English default, text language in settings, separate from voices).
  On the branch, not merged yet. **English voices: wait for the owner's go**, then add a voice-language setting
  and record `text_en` with Gemini TTS.

- **Ankabut board:** done (the owner's Gemini picture). Its web curse is now drawn by `web_overlay.dart`: wispy silk
  spun by a spider each time the webs move.
- **Voices:** all feminine lines recorded and checked by single-clip transcription (2026-12-07).
- **Shaitan curses (2026-12-07):** darkness and possession removed; new **collapse** (bone fist smashes a point
  into a pit) and **chains** (a pin binds the neighbours one turn). Pin sound = real CC0 chain recording.
  Wood-smash sound for the fist impact: being fetched by session `session_01FDen2geiK5rJcBDzLEkgXu`
  (`assets/sounds/smash.wav`, then add `Sound.smash` and play it in `_collapseHit`).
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
