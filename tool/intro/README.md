# Intro film "التلفون" (done: marketing/intro_{ar,en}.mp4, not in the app)

The owner makes the clips on TAAFT's free video generator (864x480, 8 s, gibberish audio) from our character
pictures and the prompts below; we cut them, hide flaws, and put our own voices, subtitles, music and SFX on top.

## Tools (run from a scratch folder)
- `place.py out.wav total "src.wav a b at tempo" ...`: lays voice pieces on a shot's timeline (atempo per piece).
- `shot.py clip start dur track.wav music.wav out.mp4 "t0 t1 text" ...`: one shot with burnt-in Arabic subtitles.
- `hide.py in_dir out_dir`: blackens nabbash's face inside the hood, tracking his glowing eyes (keeps the eyes).
- `film_voices.py out char [--lang en] "event|line" ...`: a character's film lines in ONE request with the game's
  own prompt builder, model order and HUMAN/DEMON filter (`make_voices_gemini.py`), so the voice matches the game.
  The auto cut often fails (models pause mid-line, 3.8-flash may read the instructions first): then cut the
  `<char>_<lang>_raw.wav` by hand (whisper per run + energy envelope).
- `align.py clip start dur "src a b [lo hi]" ...`: lip sync. The generator's gibberish audio drives the lips, so a
  joint DP fits the pieces (in order, tempo 0.85-1.35) onto that audio's speech envelope. Prints place.py specs.
- `eyes.py frames_in frames_out` + `eyes_hi.png`: shot 9's generated eyes inpainted away and replaced by shaitan's
  eyes cut from `assets/story/intro_shaitan.webp` (1200 px), with embers and a red light spill.
- `split.py`: Awad-style diagonal split (speaker + the other caller reacting in a ping-pong loop, sliding divider).
- `assemble.py [--music score.wav] out sfx_dir shots...`: joins the shots and mixes music (ducked), thunder, drone,
  smash + laugh. With `--music` the fitted score plays as is (lighter ducking, mids carved for the voices) and the
  logo is held 1.6 s for the final hit.
- `make_intro_music.py vsco_dir out.wav "shot starts"`: the Awad-style score fitted to the shots (sneaky comic
  groove per caller, suspense that stops dead, darbuka maqsum drop under the logo), played on real samples from
  VS Chamber Orchestra Community Edition (VSCO-2-CE, **CC0 1.0**, github.com/sgossner/VSCO-2-CE, SFZ branch;
  the docstring has the sparse git fetch). Rated 8.5/10 for the mix by the Gemini listener (the synth version: 3).
  sfx_dir: thunder.wav and drone.wav (numpy-synthesized) and laugh_shaitan.ogg (taken from the release APK, since
  CI makes it from OpenGameArt, which this sandbox cannot reach).

Lip timing: find mouth-open windows from the clip's own (gibberish) audio (`silencedetect`) and mouth crops tiled
at 6-8 fps; write lines that fill those windows; generate them in one TTS request per character; cut at silences.

## Shots (clip in the session uploads; c4 first take rejected: gold phone, eyes off)
| # | clip | used | line |
|---|---|---|---|
| 1 | 935c64be | 0-2.7 + 5.4-8 (xfade) | thunder |
| 2 | 210cf646 | 1.5-8 | ألو غولة! اسمعي هالخبرية!… هِهِه… في واحد جديد دخل البيت! |
| 3 | fd5238b6 | 0.5-8 | واحد جديد؟ يا عيني!… مممم… لحمو طري؟… منيح! إجا العشا! |
| 4 | 18607d01 | 2-8 (owner: shorter pause before the reply) | أوووف!… لاااا يا مجنونة! مو للأكل!… هاد بيعرف يلعب طاولة! |
| 5 | 5f3da8c8 | 0-8, face hidden | (thud) أنا بلعب!… وإذا خسر… بدفنو بإيدي. |
| 6 | 30da79ba | 0-8 | يلا يلا، بسرعة!… تِك تِك! الوقت عم يمشي!… وأنا كمان بدي إلعب معو! |
| 7 | 46da488b | 0-8 | (3 s silent stare) إنت!… إي إنت… بتعرف تلعب محبوسة؟ |
| 8 | cedf4b47 | 0-8 | silent; candles dim, he looks back |
| 9 | 41effcef (redo from the clean first frame + eye description; old 4fe21102 with eyes.py) | 0-8 | drone; then logo + smash.wav + laugh_shaitan (from the release APK) |

Music: `assets/music/bg.ogg` under everything, sidechain-ducked by the voices, fades out in shot 8.

## Done 2026-12-08
Unified voices, shot 7 voice, aligned lips, new eyes; four cuts sent: Arabic plain + Awad, English plain +
Awad (71.5 s each). Waiting for the owner's choice; then wire the intro into the app.

Then (2026-12-08) the plain cut with Awad-like music: `film_ar_music.mp4` / `film_en_music.mp4` (73.1 s).

Owner (2026-12-08 evening): nabbash's last word sounded garbled (a lip click at the piece's end, squeezed by
tempo 1.3): now `nabbash_ar_2.wav 0-1.38` at tempo 1.0, and no tuba / bass drum under his line. The logo shot began
with ~0.12 s of black that read as a gap: `seg/r10b.mp4` = r10 from 0.125 s. Shot 9's eyes still not liked: the owner
regenerates it from `shot9_start.jpg` (FLUX.2 edit of the shot-9 first frame + the shaitan portrait: one small pair
of eyes in the arch, no skull) and the prompt in the session; the full portrait is not given to the video model
(shaitan stays secret).

Owner (later): shot 4 now starts at 2.0 s of its clip (6 s, one bar shorter; the score's tune/bass follow the
bar inside each shot); abulwaqt's last line is split "وأنا كمان | بدي إلعب معو" and laid on his mouth (5.60 and 6.40,
tempo 0.9). Starts now: 0 4.92 11.42 18.92 24.92 32.92 40.92 48.92 56.92 64.92 (71.0 s).

## Owner's requests (2026-12-07)
1. **Same voice as in the game**: khayal sounded different between shots (each shot was its own TTS request with
   its own acting note). Regenerate all of a character's film lines in ONE request with the exact game style
   prompt (`lines.json` `characters.<id>.gemini`), and compare with the game clips before using them.
2. Voice for shot 7; tighter lip timing.
3. Better eyes in shot 9; if they can't be made good, the owner regenerates shot 9 with a shaitan picture.
4. An "Awad" style cut (diagonal split screens, fast cuts) as well as the plain one.
5. An English version (English voices from `text_en`-style lines, English subtitles).
