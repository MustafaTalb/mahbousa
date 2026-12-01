# Horror main menu, dark demons, scarier demon boards: design

Approved by the owner in chat on 2026-12-01 (mockups: home + play screens, then the redrawn demon).

## Why

The owner doesn't like the current menus and buttons. He wants the app to open like a modern
horror game (reference: the "Silent Shadow" title screen): a plain text menu on one side, a
dark scene on the other. The demon must be scary, not cartoonish or funny, and not "too red".
The demons you play against must look like the menu demon, and their boards must feel scary too.

## Goals

- New main menu: text-only items on the right (RTL), the hooded demon scene on the left.
- Play flow: Play → opponent type (demon / friend) + match length → demon level → character picker.
- Consistent spacing on an 8 dp grid on all menu screens; fix the button touching the card on the
  character picker.
- New menu music: scary but not annoying (slow, low, soft, no harsh highs).
- Redraw the three demon avatars (imp, marid, shaitan; 6 moods each) in the dark style.
  Shaitan = the menu demon. Imp and marid are variants of the same style.
- Make the three infernal board themes scarier.

## Non-goals

- No change to the two-player boards, the human characters, game rules, or the in-game layout.
- No paid assets or services. No AI image services (Higgsfield free tier watermarks every image).

## Anti-goals (a failure even if it works)

- Cartoon look (thick outlines, flat bright red, comic grin).
- Menu music that is shrill, loud, or busy enough to annoy on a loop.
- Cramped or inconsistent spacing.

## Approaches considered

1. **Original procedural SVG art rendered to webp (picked).** Same pipeline as the avatars
   (`tool/*.py` → sharp → committed webp). Free, original, license-clean, regenerable.
2. AI image generation (Higgsfield free): watermark on every image, unclear commercial terms. Rejected.
3. Draw everything at runtime with CustomPainter: heavier, harder to iterate on the art. Rejected.

## Decisions

### Art (`tool/demon_art.py`, shared)
- One head/face drawer with options: horns (short / wide ram / long swept), hood on/off, eye colour,
  skin tint, mood. Lighting from below (candles), forehead lost in darkness, needle teeth, no outlines.
- Moods: neutral (thin smirk), happy (grin), laugh (wide grin, squinting eyes), shocked (open mouth,
  wide eyes), angry (snarl, sharp brows, bright eyes), sad (down-turned mouth, dim eyes).
- `tool/make_menu_scene.py` → `assets/menu/demon_scene.webp` (shaitan, laugh, hands with dice, board, candles).
- `tool/make_demons.py` → `assets/avatars/{imp,marid,shaitan}_{mood}.webp` (320 px, same names as now,
  so the game code doesn't change).
  - imp: no hood, short horns, amber eyes, smaller face.
  - marid: no hood, wide ram horns, orange eyes, heavier jaw.
  - shaitan: hood, long swept horns, red-orange eyes (exactly the menu demon).

### Screens
- `HomeScreen` rewritten: black right panel (title in Aref Ruqaa, items in Amiri):
  كمّل الشوط (only with a saved match, with score line) / العب / الإعدادات / القوانين.
  Left: scene image fading into the panel; slow breathing scale, pulsing eye glow, flickering candle
  glow, rising embers; the demon laughs once when the app opens (if voice is on).
- New `PlayScreen`: "ضد مين بدك تلعب؟", two cards (demon / friend), match length 3/5/7 (default 5).
  If a saved match exists, starting a new one still asks first (moved from the old home screen).
- New `DemonPickScreen`: three demon cards (avatar, name, level, description) → existing
  `CharacterPickerScreen` with that level's infernal theme. Friend → existing `ThemePickerScreen`.
- Spacing tokens in `lib/ui/spacing.dart`: 4, 8, 16, 24, 32, 48. Screen padding 24, gaps between
  groups 24, between a button and the next element ≥ 16, touch targets ≥ 48.
  Character picker: 16 between header row and cards; header padding on the grid.

### Fonts
- Aref Ruqaa (title) and Amiri (menu text), SIL OFL 1.1, bundled in `assets/fonts/` with the license.
  Used on menu screens only.

### Music
- `tool/make_music.py` rewritten: ~32 s seamless loop. Low D drone with slow beating fifths, dark
  pad, sparse soft bell notes in Hijaz on D, soft distant heartbeat, filtered wind. Low-passed
  (no harsh highs), quiet peaks. Replaces `assets/music/bg.ogg` (menus only, as now).

### Scarier demon boards (infernal themes only)
- Darker, desaturated palettes: charred wood/stone frame, ash and dried-blood points, bone and
  black checkers.
- Painter additions for `FrameStyle.infernal`: carved skulls at the frame corners, claw scratches,
  blood drips from the top edge, dried blood stains on the field.
- In-game vs computer: a slow flickering candle-light vignette over the board area.

## Left to the builder
- Exact coordinates, gradients and animation timings.
- Ember particle count/speed (keep it light for low-end phones).

## Tests
- Update `test/resume_flow_test.dart` for the new home (resume item opens the game).
- New widget test: Play → demon → level screen shows three demons; friend → theme picker.
- Existing engine/save tests unchanged.
