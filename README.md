<div align="center">

<img src="docs/readme/banner.webp" alt="Mahbousa: title screen" width="100%">

# Mahbousa · المحبوسة

**A horror backgammon game from Damascus.** Tawla Mahbousa (the Levantine pinning variant, also known as Plakoto),
played against the residents of a haunted house.

[![Download APK](https://img.shields.io/badge/Download-APK%20for%20Android-c62828?style=for-the-badge&logo=android&logoColor=white)](https://github.com/MustafaTalb/mahbousa/releases/latest/download/mahbousa.apk)

[![Latest release](https://img.shields.io/github/v/release/MustafaTalb/mahbousa?label=release&color=b08d57)](https://github.com/MustafaTalb/mahbousa/releases/latest)
[![Build](https://github.com/MustafaTalb/mahbousa/actions/workflows/build-apk.yml/badge.svg)](https://github.com/MustafaTalb/mahbousa/actions/workflows/build-apk.yml)
![Platform](https://img.shields.io/badge/platform-Android-3ddc84?logo=android&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-Dart%203-02569B?logo=flutter&logoColor=white)
![Languages](https://img.shields.io/badge/languages-العربية%20·%20English-555)
[![License](https://img.shields.io/badge/license-all%20rights%20reserved-555)](LICENSE)

[English](#the-game) · [بالعربي](#بالعربي)

</div>

---

## The game

You inherit your grandfather's old house in Damascus, and the door locks behind you. To get out, you have to beat
the residents at their own table, one room at a time. Each of them plays on their own board and cheats with a curse.
You bring one gift of your own.

<table>
  <tr>
    <td width="50%"><img src="docs/readme/game_genie.webp" alt="Playing the Genie on his lapis board"></td>
    <td width="50%"><img src="docs/readme/game_cellar.webp" alt="The cellar: candles burning on the Candle Sheikh's board"></td>
  </tr>
  <tr>
    <td align="center"><sub>The Genie's lapis board on the roof</sub></td>
    <td align="center"><sub>The cellar: the board lit by burning candles</sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/readme/intro_genie.webp" alt="The Genie's chapter introduction"></td>
    <td width="50%"><img src="docs/readme/game_spider.webp" alt="The Spider Witch's webs on the board"></td>
  </tr>
  <tr>
    <td align="center"><sub>Every resident has a story and a curse</sub></td>
    <td align="center"><sub>The Spider Witch spins webs on your path</sub></td>
  </tr>
</table>

## Features

- **Story mode, "The House":** 8 duels through the rooms of a haunted Damascene house, from the diwan up to the roof
  and down below the cellar. Cutscenes, a portrait and a voice for every resident, and music for every room.
- **Curses that change the game:** hunger eats your pinned checkers, a hand from the soil steals your dice, a clock
  hurries every move, webs and fire close points, and a genie locks a stack in his jar. The last room keeps its
  secret.
- **Heroes with abilities:** reroll, nudge a die by one, pick a die, or roll a sure double, charged by playing.
- **A strong computer:** a neural network trained by self-play on these exact rules. It plays for khashab and mars,
  offers resignations when your game is lost, and plays at three levels.
- **Quick match** against Robo or any resident you have beaten, with their board and curse.
- **Two players** on one phone.
- **Fair dice, always:** no curse and no computer level ever touches the dice.
- **Arabic and English**, with voices in both.

<table>
  <tr>
    <td width="33%"><img src="docs/readme/modes.webp" alt="Game modes"></td>
    <td width="33%"><img src="docs/readme/heroes.webp" alt="Choose your hero"></td>
    <td width="33%"><img src="docs/readme/house.webp" alt="The rooms of the house"></td>
  </tr>
</table>

## Rules (house rules)

| | |
|---|---|
| **No hitting** | Landing on a lone opponent checker **pins** it until you leave. A point with 2+ checkers, or a lone checker that is pinning, is closed. |
| **Khashab (خشب)** | Pin the opponent's last checker on its starting point: instant win, **5 points**. |
| **Mars (مارس)** | Bear off all 15 before the opponent bears off any: **2 points**. A normal win is **1**. |
| **Match** | To 3, 5 or 7 points. Moves are final: no undo, no confirm. |

## Install

Download the latest APK and open it on your Android phone (allow installs from your browser if asked):
**[mahbousa.apk](https://github.com/MustafaTalb/mahbousa/releases/latest/download/mahbousa.apk)**.
Every update installs over the previous one.

## Build from source

```bash
flutter create . --project-name mahbousa --platforms android   # android/ is generated, not committed
flutter pub get
flutter analyze && flutter test
flutter run                                                     # with your phone connected
```

Every push to `main` is analyzed, tested, built and published by GitHub Actions as a versioned release
(`v1.0.<build>`) with release notes listing what changed.

<details>
<summary><b>Under the hood</b></summary>

- **Flutter / Dart 3**, landscape, Arabic RTL first.
- **Architecture:** Flutter's MVVM + Repository. The game rules, the AI and every curse live in a pure-Dart
  `domain/` layer with no Flutter imports; screens get repositories through `provider`.
- **AI:** a TD(λ) neural network (348 inputs, 128 hidden units, 6 outcomes: win or lose by 1, 2 or 5) chooses
  moves by expected points. The hard level also looks at every reply to the top moves. It beats the earlier
  hand-tuned AI in 71% of games.
- **Tests:** rules engine, AI, curses, story flow and widget flows; CI refuses to build if anything fails.
- More detail: [`CLAUDE.md`](CLAUDE.md).

</details>

## Credits

- **Art:** original AI-generated characters, boards and cutscenes (FLUX.2 [klein], Apache 2.0), plus the owner's
  own pictures. No real people and no existing characters.
- **Voices:** generated with Gemini TTS from original lines.
- **Sounds:** [Kenney](https://kenney.nl) (CC0) and OpenGameArt (CC0); the rest synthesized.
- **Music:** original synthesized loops on maqam scales.
- **Fonts:** Aref Ruqaa, Amiri, IM Fell English, New Rocker (SIL Open Font License).

## License

© 2026 MustafaTalb. All rights reserved: the code and the game's art, story, voices and music may not be copied,
redistributed or published without permission. Third-party fonts and sounds keep their own licences. See
[LICENSE](LICENSE).

---

<div align="center" dir="rtl">

## بالعربي

<img src="docs/readme/home_ar.webp" alt="شاشة المحبوسة الرئيسية" width="100%">

</div>

<div dir="rtl">

**المحبوسة** لعبة طاولة محبوسة بجو رعب شامي. ورثت بيت جدّك بالشام، وبابه تسكّر عليك. لتطلع لازم تغلب سكّانه
عالطاولة، غرفة ورا غرفة، وكل واحد منهم إلو رقعته ولعنته.

- **القصة "البيت":** 8 مواجهات من الديوان للسطح لتحت القبو، مع مشاهد وأصوات وموسيقى لكل غرفة.
- **لعنات بتقلب اللعب:** الجوع، الإيد اللي بتسرق الزهر، الساعة، الشبكة، القمقم، الحريق... والغرفة الأخيرة سرّها معها.
- **أبطال بقدرات:** الصبر، الحساب، الجرأة، الحظ.
- **كمبيوتر قوي:** شبكة عصبية اتعلّمت بآلاف الأشواط على هالقوانين بالزبط، وبتلعب عالخشب والمارس.
- **مباراة سريعة** ضد روبو أو أي ساكن غلبته، و**لاعبين** على نفس الجوال.
- **الزهر عادل دايمًا:** لا لعنة ولا كمبيوتر بيلمسوه.
- **القوانين:** الخشب 5 • المارس 2 • العادي 1، والشوط لـ 3 أو 5 أو 7. اللي بينلعب ما بيرجع.

**[نزّل آخر نسخة (APK)](https://github.com/MustafaTalb/mahbousa/releases/latest/download/mahbousa.apk)**

</div>
