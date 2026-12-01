# Horror Menu, Dark Demons, Scarier Demon Boards: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the menus with a horror title screen and play flow, redraw the three demons in the dark style, new menu music, and scarier infernal boards.

**Architecture:** Art is procedural SVG in `tool/` rendered to committed webp (same as avatars). Flutter gets two new screens (`PlayScreen`, `DemonPickScreen`), a rewritten `HomeScreen`, spacing tokens, bundled OFL fonts. Board changes live only in the infernal branch of `BoardBackgroundPainter` plus a flicker overlay in `GameScreen`.

**Tech Stack:** Flutter/Dart, Python 3 + node `sharp` (art), numpy/scipy + ffmpeg (music).

**Spec:** `docs/superpowers/specs/2026-12-01-horror-menu-design.md`

## Global Constraints

- No change to two-player boards, human characters, rules, in-game layout.
- Avatar file names unchanged: `assets/avatars/{imp,marid,shaitan}_{neutral,happy,laugh,shocked,angry,sad}.webp`, 320 px.
- Spacing tokens 4, 8, 16, 24, 32, 48; screen padding 24; button → next element ≥ 16; touch targets ≥ 48.
- Fonts: Aref Ruqaa (title), Amiri (menu text), OFL 1.1, menu screens only.
- UI strings in Levantine Arabic; RTL.
- Music: menus only, low-passed, quiet, seamless loop.

## Review Focus

- Small/short phones (height ~320 dp landscape): home menu and play cards must not overflow → widget test at 640×320.
- No saved match: home shows no "كمّل الشوط" item → test.
- Saved match + starting a new one from Play asks before discarding → test.
- Back navigation from Play/DemonPick returns to home with the resume item refreshed → covered by `SavedMatch.summary` listener (existing).
- Voice off: the home laugh must not play → guard on `AppSettings.voiceOn` (Sfx.voice already checks; verify).

---

### Task 1: Shared demon art + avatars + menu scene

**Files:**
- Create: `tool/demon_art.py` (head drawer), `tool/make_demons.py`
- Modify: `tool/make_menu_scene.py` (use `demon_art`)
- Output (committed): `assets/avatars/{imp,marid,shaitan}_*.webp`, `assets/menu/demon_scene.webp`

**Interfaces:**
- Produces: `demon_art.S` (svg builder), `demon_art.head(s, kind: str, mood: str, cx: float, cy: float, scale: float)` where kind ∈ {"imp","marid","shaitan"}, mood ∈ the 6 moods; `demon_art.render(svg_text, out, width)`.

- [ ] Step 1: Move `S`, `horns`, `face` into `demon_art.py`; parametrize by kind (horn shape, hood, eye colour, face width) and mood (mouth, eyes, brows).
- [ ] Step 2: `make_demons.py` writes 18 portraits (dark bg with low red glow, head + shoulders/hood) at 320 px.
- [ ] Step 3: `make_menu_scene.py` uses `head(s, "shaitan", "laugh", 500, 330, 1.0)`; output identical in look to the approved scene.
- [ ] Step 4: Run both scripts; check 18 files + scene exist; view a contact sheet of all 18.
- [ ] Step 5: Commit.

### Task 2: Fonts, spacing tokens, assets

**Files:** Create `assets/fonts/ArefRuqaa-Bold.ttf`, `assets/fonts/Amiri-Regular.ttf`, `assets/fonts/Amiri-Bold.ttf`, `assets/fonts/OFL.txt`, `lib/ui/spacing.dart`; Modify `pubspec.yaml` (fonts `ArefRuqaa`, `Amiri`; assets `assets/menu/`).

**Interfaces:** Produces `class Sp { static const double xs = 4, s = 8, m = 16, l = 24, xl = 32, xxl = 48; }`, font families `'ArefRuqaa'`, `'Amiri'`.

- [ ] Step 1: Download TTFs, add OFL text; register in pubspec.
- [ ] Step 2: `flutter analyze` clean; commit with Task 3.

### Task 3: New HomeScreen

**Files:** Rewrite `lib/ui/home_screen.dart`; Create `lib/ui/menu_scene.dart` (`MenuScene` widget: image + breathing + eye glow + candle flicker + embers); Modify `test/resume_flow_test.dart`.

**Interfaces:**
- Consumes: `GameScreen.fromSaved`, `SavedMatch.summary`, `Sp`, fonts.
- Produces: `HomeScreen` items with keys `Key('menu_resume')`, `Key('menu_play')`, `Key('menu_settings')`, `Key('menu_rules')`; `MenuScene({double laughDelayMs})`.

- [ ] Step 1: Update `resume_flow_test`: with a saved match, `find.byKey(Key('menu_resume'))` exists and tapping it pushes `GameScreen`; with none, it's absent; at 640×320 no overflow exceptions.
- [ ] Step 2: Run → fails (keys missing).
- [ ] Step 3: Implement. Eye glow centres in scene image space: (456,300) and (544,300) of 1000×760; candle flames (408,548), (592,548). Laugh once per app launch via `Sfx.voice('laugh_shaitan')` after 700 ms.
- [ ] Step 4: Tests pass; commit.

### Task 4: PlayScreen + DemonPickScreen

**Files:** Create `lib/ui/play_screen.dart`, `lib/ui/demon_pick_screen.dart`; Create `test/menu_flow_test.dart`.

**Interfaces:** Produces `PlayScreen()`, `DemonPickScreen({required int target})`. Keys: `Key('play_demon')`, `Key('play_friend')`, `Key('len_3')`, `Key('len_5')`, `Key('len_7')`, `Key('demon_easy')`, `Key('demon_medium')`, `Key('demon_hard')`.

- [ ] Step 1: Tests: Home → `menu_play` → PlayScreen; `play_demon` → DemonPickScreen shows 3 demon names (العفريت، المارد، شيطان العتمة); `play_friend` → `ThemePickerScreen`; with a saved match, tapping `play_demon` shows dialog title "عندك شوط ما خلص".
- [ ] Step 2: Run → fails.
- [ ] Step 3: Implement (match length default 5, demon → `CharacterPickerScreen(mode: vsComputer, level, target, theme: infernalThemes[level.index])`).
- [ ] Step 4: Pass; commit.

### Task 5: Spacing on existing menu screens

**Files:** Modify `lib/ui/character_picker_screen.dart`, `lib/ui/theme_picker_screen.dart`, `lib/ui/settings_screen.dart`.

- [ ] Step 1: Screen padding `Sp.l`, header→content gap `Sp.m`, card gaps `Sp.m`, buttons min height 48.
- [ ] Step 2: Golden-free check: widget test at 640×320 that pumps CharacterPickerScreen (vs computer) without overflow; commit.

### Task 6: Menu music

**Files:** Rewrite `tool/make_music.py`; output `assets/music/bg.ogg`.

- [ ] Step 1: 32 s loop: D1/A1 drone with slow beating, dark pad (low-passed saw ~600 Hz), bell notes in Hijaz on D every ~4 s (soft, 3 s decay), heartbeat thumps (~55 bpm, very soft), filtered wind. Global low-pass 4 kHz, peak −6 dBFS, 0.5 s crossfade at the loop seam.
- [ ] Step 2: Render, check duration ≈ 32 s and peak ≤ −5 dBFS with ffmpeg volumedetect; commit.

### Task 7: Scarier infernal boards + flicker

**Files:** Modify `lib/ui/board_theme.dart` (3 infernal themes), `lib/ui/board_painter.dart` (infernal: `_skulls`, `_scratches`, `_drips`, `_stains`), `lib/ui/game_screen.dart` (flicker vignette when `mode == vsComputer`).

- [ ] Step 1: Palettes: frame near-black charred, points dried blood `#2A0606→#5E0B0B` and ash `#1E1B19→#4A443F`, checkers bone `#D9CCB0` / black with red rim.
- [ ] Step 2: Painter additions drawn once in the static background painter; flicker overlay = `AnimationController` (2.4 s, repeat) driving a radial vignette opacity 0.25–0.4 with two-sine jitter, `IgnorePointer`.
- [ ] Step 3: Existing tests pass; render a board screenshot via a widget test `matchesGoldenFile` is NOT used; eyeball with `flutter test` + `RepaintBoundary.toImage` dump; commit.

### Task 8: Docs, CI, release

- [ ] Update CLAUDE.md code map + assets table (fonts license, new tools).
- [ ] `flutter analyze`, `flutter test` green; push branch; fast-forward `main`; watch CI; verify release.
