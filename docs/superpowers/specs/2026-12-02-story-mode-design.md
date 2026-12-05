# Story mode "البيت" — design

Approved by the owner (handoff 2026-12-02). This file fixes the decisions the handoff left open.

## Story

You inherit your grandfather's old house in Damascus. In the abandoned room (the home screen) the board is
set, the door locks, and to leave you must beat the house's residents one by one.

## Scope

- Story mode only: curses and abilities never apply to "العب" (vs demon / vs friend). House rules unchanged there.
- Story duels are **not saved** (they are short). Leaving a duel abandons it: no loss counted, nothing saved,
  and the quick-play saved match is left untouched.
- Rewards (villain boards) and the optional puzzles need villain art first: they are a follow-up plan.

## Format

- Duel to **2 points**; chapter 1 (tutorial) is **one game** (target 1); chapters 6 and 7 to **3**.
  Khashab 5 / mars 2 still count.
- Stars (best kept): won with a mars or khashab game in the duel = 3; else final margin >= 2 = 2; else 1.
- Chapter `i` is unlocked when chapter `i-1` has at least one star. Replay any chapter any time.
- Anti-frustration: after **3 lost duels** against a chapter, the hero gets **+1 ability use per game** there.
- No hints (removed); abilities are charge meters (see CLAUDE.md).
- Resign offers stay (judged by the net's outcome probabilities).

## Villains

| # | id | Name | Room | Curse | AI | Target |
|---|---|---|---|---|---|---|
| 1 | khayal | الخيال | الديوان | none, tutorial notices | medium | 1 |
| 2 | ghoula | الغولة | المطبخ | hunger: a pin held 5 of her turns sends the checker back onto the hero's farthest checker (only if 6+ pips back), max 2 | medium | 2 |
| 3 | nabbash | النبّاش (hooded gravedigger, face never shown) | الحديقة | steal: on a hero double the hero plays 3 moves; the 4th is stolen (hand-from-the-soil animation) and he plays it with his own checkers before rolling | medium | 2 |
| 4 | abulwaqt | أبو الوقت | غرفة الساعة | clock | medium | 2 |
| 5 | ankabut | ساحرة العناكب (Spider Witch) | العلّية | web: 2 webs on empty points of the hero's middle path (rel 6..17); the hero cannot land there; re-spun every 3 villain turns | hard | 3 |
| 6 | mared | المارد | السطح | jar: every 3 of his turns he locks the hero stack that hurts most for 2 hero turns (cannot move, nothing lands) | hard | 3 |
| 7 | shumu | شيخ الشموع | القبو | darkness: from his rearmost to his frontmost checker, after his first move; creeps in, lit within 1 point of the hero's checkers | hard | 3 |
| 8 | shaitan | شيطان العتمة | تحت البيت | darkness + possession: once per game (after the hero's 3rd turn, 40% per turn, only with 3+ choices) he plays the hero's turn with the worst move | hard | 3 |

House order follows the geography: ground floor (diwan, kitchen, garden), up (clockroom, attic, roof), then down
(cellar, under the house). Owner rule: every curse hinders the hero and never copies a hero ability.
The AI is the trained neural net (medium = 1-ply, hard = + every opponent reply on the top 5).

Villains are `Character`s (`demon: 1`: red styling, no laugh clip; only shaitan has `laugh_shaitan`).
Old saves store `marid` for the removed demon and `characterById('marid')` maps it to shaitan, so the story
villain المارد uses the id **`mared`**.
Until their art exists, avatars fall back to a dark tile with the villain's initial.

## Curses

- **Hunger** (`HungerTracker`, pure Dart; only pins in the bottom half of the board (points 0..11) count, and the checker goes back only onto the hero's own stack at his start point, so eating never hurts her or gives a cheap khashab): after each villain turn, every point where the villain pins a hero
  checker gets +1; at 5 the checker is eaten: `pin[a] = none` and the checker goes to the hero's mother point
  (23), only if that point is empty or the hero's own top (otherwise it waits and is checked again next turn).
  At most 2 eaten per game. A counter is dropped when the pin is gone. The board shows the turns left (5-4-3-2-1)
  on each counted pinned checker. Eating is a game event (pin sound, notice "الغولة أكلت حجرك!").
- **Darkness** (`darkPoints`, pure, UI only): the bottom half of the board (points 0..11) is covered in black smoke; each hero checker (top or pinned) lights its point and the points before and after. Dark points look the same whether empty or not (no markers); destination rings on dark points sit at the base; villain trails and flights into the dark are hidden.
- **Cursed dice** (`shouldReroll`, pure, in the AI isolate via `AiPlayer.wantsReroll`): best 1-ply score of the
  rolled dice vs the mean over the 21 rolls (weighted 1/36, 2/36); reroll when `best < mean - 25`. Rerolls per
  game from the chapter (2 / 1). Notice "المارد لعن الزهر!" and a second dice throw.
- **Clock** (VM only): 10 s per move, 15 s for the first move of a turn; the countdown starts 400 ms after the
  turn starts / after each move (animations); timeout plays a random allowed move (`Random`) and restarts.
  Not running during auto-played forced moves or while a hint is computed. A ring around the dice tray shows it.
- **Bet** (`Cube`, pure; AI via `AiPlayer.winChance`): cube 1 -> 2 -> 4 (max 4), centred at start. Before
  rolling, the player who owns the cube (or anyone while centred) may double. The villain doubles when its win
  chance >= 0.70, takes when >= 0.25 (else drops). A drop ends the game: the doubler wins cube-value points
  (normal win). Every game result is multiplied by the cube. Cube resets each game.

## Hero abilities (per game; button next to the hint bulb)

| Hero | Ability | Uses | When |
|---|---|---|---|
| hajji | صبر: reroll both dice | 1 | your turn, after rolling, before your first move |
| fahad | حساب: +1 or -1 on one die (1..6) | 2 | your turn, after rolling, before your first move |
| nimer | جرأة: choose one die's value, the other random | 1 | before rolling |
| yasmin | حظ: the roll is a double for sure (value random) | 1 | before rolling |

- With a dice ability left, forced turns are **not** auto-played and a turn with no moves waits 2.5 s before
  passing (so the ability can still be used).

## Code

- `lib/domain/story/`: `chapter.dart` (Curse, Chapter, chapters), `ability.dart` (Ability, heroAbility,
  dice options), `hunger.dart`, `darkness.dart`, `cursed_dice.dart`, `cube.dart`, `prayer.dart`, `stars.dart`.
- `lib/domain/game/ai_player.dart`: `wantsReroll`, `winChance`. `resign.dart`: public `estimateWinChance`.
- `lib/data/repositories/story_repository.dart`: hero id, stars and losses per chapter, unlocked.
- `GameViewModel(story: StoryContext?, storyRepo: StoryRepository?)` — curses, abilities, cube, clock, story
  names, records the result at match over.
- `ui/features/story/`: `StoryScreen` (hero picker on first visit, rooms row), `ChapterIntroScreen`;
  game widgets: `AbilityButton`, `CubeControls`, `ClockRing`; `ResultOverlay` story buttons and stars.
- Home menu gets "القصة" above "العب".
- Lines for the 7 villains in `lines.json` (same events as the others); Gemini voice settings per villain.
