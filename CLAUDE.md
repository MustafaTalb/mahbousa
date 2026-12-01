# المحبوسة (Mahbousa) — Claude Code guide

Flutter game of **Tawla Mahbousa** (Levantine backgammon variant, a.k.a. Plakoto), Android-first, landscape, Arabic RTL UI.

## Talking to the owner (Mustafa)

- Reply in **Arabic, Levantine dialect**, short and phone-friendly. Never write progress notes or summaries in other languages (he can only read Arabic or English).
- He is a Flutter developer (back after a break), so technical terms are fine, but keep explanations short.
- He cares a lot about feel: visuals, animations, sounds, and characters. When he sends a screenshot, treat it as the spec.

## House rules (do not change without asking)

- No hitting: landing on a lone opponent checker **pins** it until the pinner leaves.
- A point with 2+ checkers, **or a lone checker that is pinning**, cannot be landed on.
- **Khashab (خشب)**: pinning the opponent's last checker on its start point = instant win, **5 points**.
- **Mars (مارس)**: bear off all 15 before the opponent bears off any = **2 points**. Normal win = 1.
- Match to 3 / 5 / 7 (default 5). First game starts with an opening roll; afterwards the **winner starts**.
- Must use as many dice as possible; if only one die can be used, it must be the larger.
- **No undo and no confirm** in any mode: moves are final, the turn passes automatically.

## Run and build

```bash
flutter create . --project-name mahbousa --platforms android   # android/ is generated, not committed
flutter pub get
flutter test            # engine tests (rules, khashab, mars, bear-off, AI beats random)
flutter run             # on a USB-connected phone
flutter build apk --release
```

CI (`.github/workflows/build-apk.yml`) runs on every push to `main`: runs `flutter test` first (a failure stops the build, no release), generates audio, copies `android_overlay/` (launcher icon) over the generated `android/`, builds the APK, and publishes a GitHub release.

Signing: the release APK is signed with the "debug" keystore `flutter create` wires up. CI copies a fixed one into `~/.android/debug.keystore` (PKCS12, alias `androiddebugkey`, password `android`), so every build updates the installed app. It is committed at `tool/signing/mahbousa.keystore`: the owner chose this because the agent cannot set Actions secrets, knowing the repo is public. The secret `MAHBOUSA_KEYSTORE` (base64), if ever set, takes priority. Never change the key, or installed apps stop updating. Cert SHA-256 starts `64:1F:21:BC`; CI prints it after the build. For the Play Store, use Play App Signing (Google holds the app key).
Latest APK: https://github.com/MustafaTalb/mahbousa/releases/latest/download/mahbousa.apk
Add `[skip ci]` to commit messages for docs-only changes.

## Code map

```
lib/
  main.dart                    landscape lock, RTL, loads settings/lines/sfx, music lifecycle
  game/engine.dart             rules: BoardState (tc/cnt/pin/off arrays), moves, pins, bear-off, results,
                               allTurns (max-dice rules), TurnRules (step-by-step legality for human input)
  game/ai.dart                 heuristic evaluate() with EvalWeights; easy/medium = 1-ply + noise 35/12;
                               hard = 2-ply: top 6 turns by 1-ply, each scored by replyValue() (expected value
                               over the opponent's 21 rolls, opponent plays its best reply). Runs in an isolate
                               (MatchController._think). chooseTurnGreedy = old hard, kept for benchmarks
  game/match_controller.dart   ChangeNotifier: phases, dice, human taps (incl. combined-dice paths 5+2=7),
                               AI turns, scoring, emits GameEvent (dice/move/result) for sounds & animations;
                               toJson()/resume: snapshot = turn-start board + dice + human moves played
                               (no re-roll on resume; AI turn restarts with the same dice)
  characters/characters.dart   4 human characters + 3 demons (imp/marid/shaitan by AI level), lines loader
  characters/avatar.dart       Avatar widget (pre-rendered webp per mood) + precache
  audio/sfx.dart               effects + character voice clips (audioplayers), global audio focus = none
  audio/music.dart             background loop, menus only (Music.setInGame)
  settings/app_settings.dart   music/sfx/voice on-off + volume (shared_preferences)
  settings/saved_match.dart    unfinished match, saved on every change; home screen shows "كمّل الشوط"
  ui/board_painter.dart        BoardGeometry, BoardBackgroundPainter (static, per theme), BoardPainter
                               (checkers 3D, highlights, flight, sparks, chains on pinned checkers)
  ui/board_theme.dart          5 luxury themes (two-player) + 3 infernal themes (vs computer, by level)
  ui/dice.dart                 3D dice drawing + throw animation on the board
  ui/game_screen.dart          board + side panel (big character cards: white top, black bottom), bubbles, overlay
  ui/home_screen.dart, theme_picker_screen.dart, character_picker_screen.dart, settings_screen.dart
test/engine_test.dart        rules
test/match_save_test.dart    save/resume of the match controller
android_overlay/             files copied over generated android/ in CI (launcher icons from tool/make_icon.py)
tool/                          asset generators (see below), reference/ = Python twin of the engine
tool/ai_bench.dart             new hard vs old greedy, mirrored dice (dart compile exe it; ~4 min for 200 games)
tool/ai_tune.dart              coordinate search over EvalWeights with 1-ply self-play
```

Board indexing: absolute points 0..23. White starts on 23 and moves to 0 (home 0..5); black starts on 0 and moves to 23 (home 18..23). `relOf/absOf` convert to player-relative.

## Assets pipeline

| Asset | Source | How |
|---|---|---|
| `assets/avatars/*.webp` | original SVG art | `python3 tool/make_avatars.py assets/avatars` (needs `rsvg-convert` + node `sharp`). 7 characters x 6 moods. Committed. |
| `assets/data/lines.json` | single source of truth for character lines + voice settings | edit by hand; Dart shows `text`, CI speaks it |
| `assets/voices/*.ogg` | generated in CI (not committed), cached by hash of `lines.json` + `make_voices.py` (only a complete set is cached) | `tool/make_voices.py`: Microsoft neural voices via `edge-tts` reading the diacritized `say` text (voice + fallback per character), Piper `ar_JO-kareem` (MIT) fallback, humans: no pitch shifting, light polish only; ffmpeg fx for demons, CC0 evil laughs from OpenGameArt. `speech.platform.bing.com` is blocked in the agent sandbox, so voices can only be generated in CI. Better option researched: Gemini 3.1 Flash TTS (free tier, expressive, needs an API key the owner hasn't added) |
| `assets/sounds/dice.wav, move.wav, bearoff.wav` | replaced in CI by Kenney Casino Audio (CC0) | `tool/use_real_sounds.py`; synthesized fallbacks from `tool/make_sounds.py` are committed |
| `android_overlay/.../mipmap-*` | original SVG art (black checker pinning an ivory one + die) | `python3 tool/make_icon.py` (needs node `sharp`). Legacy + adaptive + monochrome. Committed. |
| `assets/music/bg.ogg` | original synthesized loop (maqam Hijaz, oud + darbuka) | `tool/make_music.py` |

Voice note: `edge-tts` uses Microsoft's online read-aloud service unofficially. Fine for personal use; before publishing on the Play Store, switch to official Azure Speech (has a free tier) with the same voice names.

## Conventions

- UI strings are Levantine Arabic. App is wrapped in `Directionality(rtl)`; custom painters use physical coordinates.
- Keep the engine pure Dart (no Flutter imports) so `flutter test` stays fast.
- Every rules change: update `test/engine_test.dart` (and `tool/reference/engine.py` if tuning the AI).
- Avoid real people's voices/likeness and copyrighted characters; use original art and CC0/MIT assets, and note the license here.
