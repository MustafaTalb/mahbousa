# Handoff for the next session

Read `CLAUDE.md` first (the game, the rules you must not break, tech, architecture, pipelines). This file is the
current state and how to start.

## State (2026-12-05 evening)

- `main` = everything, and the latest APK is built from it: the neural net AI, the house order by geography, the
  curses (hunger, steal, clock, web, jar, darkness, possession), النبّاش with the steal animation, and the cleanup.
- The working branch was `claude/art-batches` (merged). Start a new branch for new work.
- Tests: 95 passing; `flutter analyze` 0 issues.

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

- **Quick match: every villain unlocked** for the owner's testing (`PlayViewModel.unlockAllForTesting` returns
  true; `test/menu_flow_test.dart` follows it). Set it back to false when he says so. شيطان العتمة stays out.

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
