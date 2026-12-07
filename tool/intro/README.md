# Intro film "التلفون" (work in progress)

The owner makes the clips on TAAFT's free video generator (864x480, 8 s, gibberish audio) from our character
pictures and the prompts below; we cut them, hide flaws, and put our own voices, subtitles, music and SFX on top.

## Tools (run from a scratch folder)
- `place.py out.wav total "src.wav a b at tempo" ...`: lays voice pieces on a shot's timeline (atempo per piece).
- `shot.py clip start dur track.wav music.wav out.mp4 "t0 t1 text" ...`: one shot with burnt-in Arabic subtitles.
- `hide.py in_dir out_dir`: blackens nabbash's face inside the hood, tracking his glowing eyes (keeps the eyes).
- `eyespr.png`: shaitan's eyes cut from `assets/avatars/shaitan_angry.webp` (irises + glow only), pasted over the
  generated eyes of shot 9 after inpainting them away.

Lip timing: find mouth-open windows from the clip's own (gibberish) audio (`silencedetect`) and mouth crops tiled
at 6-8 fps; write lines that fill those windows; generate them in one TTS request per character; cut at silences.

## Shots (clip in the session uploads; c4 first take rejected: gold phone, eyes off)
| # | clip | used | line |
|---|---|---|---|
| 1 | 935c64be | 0-2.7 + 5.4-8 (xfade) | thunder |
| 2 | 210cf646 | 1.5-8 | ألو غولة! اسمعي هالخبرية!… هِهِه… في واحد جديد دخل البيت! |
| 3 | fd5238b6 | 0.5-8 | واحد جديد؟ يا عيني!… مممم… لحمو طري؟… منيح! إجا العشا! |
| 4 | 18607d01 | 0-8 | أوووف!… لاااا يا مجنونة! مو للأكل!… هاد بيعرف يلعب طاولة! |
| 5 | 5f3da8c8 | 0-8, face hidden | (thud) أنا بلعب!… وإذا خسر… بدفنو بإيدي. |
| 6 | 30da79ba | 0-8 | يلا يلا، بسرعة!… تِك تِك! الوقت عم يمشي!… وأنا كمان بدي إلعب معو! |
| 7 | 46da488b | 0-8 | (3 s silent stare) إنت!… إي إنت… بتعرف تلعب محبوسة؟ — voice still missing |
| 8 | cedf4b47 | 0-8 | silent; candles dim, he looks back |
| 9 | 4fe21102 | 0-8, eyes replaced | drone; then logo + smash.wav + laugh_shaitan (from the release APK) |

Music: `assets/music/bg.ogg` under everything, sidechain-ducked by the voices, fades out in shot 8.

## Owner's open requests (2026-12-07)
1. **Same voice as in the game**: khayal sounded different between shots (each shot was its own TTS request with
   its own acting note). Regenerate all of a character's film lines in ONE request with the exact game style
   prompt (`lines.json` `characters.<id>.gemini`), and compare with the game clips before using them.
2. Voice for shot 7; tighter lip timing.
3. Better eyes in shot 9; if they can't be made good, the owner regenerates shot 9 with a shaitan picture.
4. An "Awad" style cut (diagonal split screens, fast cuts) as well as the plain one.
5. An English version (English voices from `text_en`-style lines, English subtitles).
