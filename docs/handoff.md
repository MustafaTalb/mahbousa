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
- **English (2026-12-07, voices finished 2026-12-11):** all texts done (Arabic is the default, English from settings).
  Voice language in settings (follows the text language until set). **All 349 English clips exist.** The 99 that
  were missing were recorded again; split errors (a neighbour's words at the start or end of a clip) were fixed
  by cutting at the pauses. `tool/check_voices.py --lang en` still lists about 45 BAD: they are the transcriber
  mishearing "Shesh Besh" / "Khashab" / "Double six" (66) / the accent, or stopping after the first pause.
  Listen before redoing any of them.

- **Ankabut board:** done (the owner's Gemini picture). Its web curse is now drawn by `web_overlay.dart`: wispy silk
  spun by a spider each time the webs move.
- **Voices:** all feminine lines recorded and checked by single-clip transcription (2026-12-07).
- **Shaitan curses (2026-12-07):** darkness and possession removed; new **collapse** (bone fist smashes a point
  into a pit) and **chains** (a pin binds the neighbours one turn). Pin sound = real CC0 chain recording.
  Fist impact = `Sound.smash` (CC0 wood hit + splintering). Both sounds approved by the owner.
- **Shaitan board:** redone 2026-12-11 from the owner's Gemini pictures (board + skull checkers), via `PICTURES` in `tool/make_board.py`.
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

## Game layout (2026-12-11, on the branch, not merged)

Owner's mockup: narrow right panel (round portraits, pause, vertical ability bar) and a realistic floor under the
board. Done: `sidePanelWidth` 128 dp on phones (15% up to 220 on tablets), board aspect capped at
`kMaxBoardAspect` 1.66, 9 floor pictures in `assets/backdrops/` (`tool/backdrop_art.json`), the cellar's floor
darkens with its candle intro. On phones the board is height-limited, so the board now takes the full screen height (no
vertical margin; the cellar keeps 16 dp on top for its flames): about 637x384 dp instead of 593x368 on his phone. He then picked design 1 of 3 (bronze medallions, no panel box) and asked for the roll button between the board
and the panel. Waiting for his look on the phone.

## 3D villain trial (2026-12-11, next session)

The owner wants a first-person feel: at big moments (pin, khashab, curse) the camera rises from the board to the
villain sitting across the table, breathing. A 2.5D HTML mock (layered pictures) was rejected: "looks like stacked
pictures, not 3D". Plan: try one real 3D villain.
- Input picture: `tool/model3d/shaitan_bust.png` (FLUX edit of shaitan's base, waist up, grey background).
  `tool/model3d/fpv_end_frame.jpg` is a cinematic first-person still (for TAAFT video prompts).
- Tool: TRELLIS (MIT) on Hugging Face (`trellis-community/TRELLIS` space) -> GLB. Then show it in a three.js scene
  (Chromium here renders WebGL): the demon behind a table with our board, a breathing idle, a camera move from the
  board up to him; record a video for the owner.
- Environment: the session must run on the "mahbousa" environment with hosts huggingface.co and
  trellis-community-trellis.hf.space allowed, plus the Cloudflare and Gemini keys (they were only on Default).
- If it works, the app route is Unity in Flutter (`flutter_unity_widget`, MIT) or pre-rendered video; decide with
  the owner. Unreal cannot be embedded in Flutter.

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
