# Handoff for the next session

Read `CLAUDE.md` first (the game, the rules you must not break, tech, architecture, pipelines). This file is the
current state and how to start.

## State (2026-12-11 night)
- `main` = v1.0.49: character cards (bronze-framed portraits), pictures preloaded before every screen, one bronze
  design language for every screen (frontend-design skill), side panel and mode cards restyled, home candles that
  go out per beaten resident, README/licence/versioned releases.
- On the branch, not merged: speech bubbles restyled (dark panel, thin bronze or red edge).
- Tests: 134 passing; `flutter analyze` 0 issues.
- Owner to test on the phone: pictures instant between screens? candle going out after beating الخيال?
- Owner to do by hand: the repo's About box (description, website, topics); settings writes are blocked here.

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

## 3D villain trial (2026-12-11, REJECTED by the owner: "the worst model I've seen")

Goal: at big moments (pin, khashab, curse) the camera rises from the board to the villain across the table, breathing.
The 2.5D layered mock was rejected. A TRELLIS single-image 3D model in a three.js scene was also rejected (GLB and scene deleted; only
`make_glb.py` kept). Single-image 3D is far below the quality bar. Next step offered: AI image-to-video clips from
our own art (as in the marketing intro), played in the app.
- `tool/model3d/make_glb.py <picture> <out.glb> [--seed --steps --simplify --tex]`: TRELLIS space (MIT) via
  gradio_client. Anonymous ZeroGPU quota here is 0; the "mahbousa" environment has the owner's Hugging Face token as a
  network secret for huggingface.co and trellis-community-trellis.hf.space. The script sends it as `Authorization`
  (gradio_client's own `token=` uses `x-hf-authorization`, which the proxy does not fill). Each run costs ~2 min of
  the free daily GPU quota.
- `tool/model3d/shaitan.glb`: from `shaitan_bust.png`, seed 1, simplify 0.85, texture 2048 (0.95 baked visible
  triangles into the skull). TRELLIS turns his curled horns into round "ears" on every seed, so the scene folds those
  vertices into the hood and adds procedural spiral ram horns.
- `tool/model3d/scene/scene.html` (three.js 0.170): dark table + `shaitan_wide.webp` board; breathing and head sway in
  a vertex shader (no rig), hot texture colours (eyes, ember cracks) glow and pulse, eye sprites, embers, smoke, a
  camera that starts on the board and rises to him. `record.js` renders frames in Chromium; the audio for the trial
  was a synthesized drone + breathing synced to the chest + `shaitan_gloat_1`.
- If the owner likes it, the app route is Unity in Flutter (`flutter_unity_widget`, MIT) or pre-rendered clips per
  villain; decide with him. Unreal cannot be embedded in Flutter.
- Environment: "mahbousa" has hosts huggingface.co and trellis-community-trellis.hf.space and the Cloudflare key.
  The Gemini key (header `x-goog-api-key`) cannot be saved from the credential card; the owner must add it in the
  environment settings (Network secrets) for voice work.

## Waiting for the owner's feedback (ask after he plays the new build)

- **Difficulty of chapters 1-4:** medium (net 1-ply) is already stronger than the old hard AI. If too hard, make
  medium weaker without "dumb" moves, e.g. pick among near-equal moves with noise in equity, or play 2nd-best
  now and then.
- **Balance of the new curses:**
  - jar: every 3 of his turns, 2 hero turns;
  - steal: every hero double;
  - hunger: 5 turns, 6+ pips setback, max 2.
- **Sounds:** the door creak (Kenney RPG) and the ability-ready sound. CI takes the *preview* file from the
  OpenGameArt "Teleport Spell" page; replace it with the full file if it sounds cut.
- **Old saves:** whoever beat the old gambler chapter (`majlis`) must beat the garden chapter again (unlocks are by
  index; the stars were stored by chapter id).

## Ideas offered, not done

- Unreal Engine / Blender version later. The net carries over: same encoding + forward pass + weights file.
- More strength if wanted: train on from `tool/nn/v2_latest.bin` (lr 0.005), bench against `tool/nn/net.bin`
  with `tool/nn_bench.dart`, and export only if it wins clearly.
