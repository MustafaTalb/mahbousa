import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/data/services/key_value_store.dart';
import 'package:mahbousa/ui/features/home/views/home_screen.dart';
import 'package:mahbousa/ui/features/home/widgets/menu_scene.dart';

import 'helpers/harness.dart';

void main() {
  test('a beaten resident puts out one candle; seen candles are remembered; a new story relights',
      () async {
    final store = InMemoryKeyValueStore();
    final repo = StoryRepository(store);
    await repo.load();
    repo.heroId = 'hajji';
    expect(repo.candlesOut, 0);
    repo.record('diwan', won: true, stars: 1);
    repo.record('kitchen', won: true, stars: 3);
    repo.record('garden', won: false, stars: 0);
    expect(repo.candlesOut, 2);
    expect(repo.candlesSeen, 0, reason: 'the new ones go out in front of the player');
    repo.markCandlesSeen();
    expect(repo.candlesSeen, 2);

    final again = StoryRepository(store);
    await again.load();
    expect(again.candlesSeen, 2, reason: 'saved');

    again.record('abyss', won: true, stars: 3);
    expect(again.candlesOut, 2, reason: 'the red candle (the secret one) never goes out');

    again.reset();
    expect(again.candlesOut, 0);
    expect(again.candlesSeen, 0);
  });

  testWidgets('the home room puts out the new candles, then marks them seen', (tester) async {
    final app = await TestApp.create();
    app.story.heroId = 'hajji';
    app.story.record('diwan', won: true, stars: 2);
    app.story.record('kitchen', won: true, stars: 2);
    await app.pump(tester, const HomeScreen());
    final scene = tester.widget<MenuScene>(find.byType(MenuScene));
    expect(scene.candlesOut, 2);
    expect(scene.candlesSeen, 0);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(app.story.candlesSeen, 2);
    expect(tester.widget<MenuScene>(find.byType(MenuScene)).candlesSeen, 2);
    await tester.pump(const Duration(seconds: 30));
  });
}
