import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/data/services/key_value_store.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/ui/features/home/views/home_screen.dart';
import 'package:mahbousa/ui/features/play/view_models/play_view_model.dart';

import 'helpers/harness.dart';

void main() {
  test('a villain beaten once stays open in quick match, even after a new story', () async {
    final store = InMemoryKeyValueStore();
    final story = StoryRepository(store);
    await story.load();
    final vm = PlayViewModel(story);
    bool open(String id) => vm.quickOpponents.firstWhere((o) => o.character.id == id).unlocked;
    expect(open('khayal'), isFalse);
    story.record('diwan', won: true, stars: 1);
    expect(open('khayal'), isTrue);
    story.reset();
    expect(open('khayal'), isTrue);
    final again = StoryRepository(store);
    await again.load();
    expect(again.beaten('diwan'), isTrue);
    expect(again.unlocked(1), isFalse); // the story itself starts over
    // the final boss has no card until beaten
    expect(vm.quickOpponents.any((o) => o.character.id == 'shaitan'), isFalse);
  });

  test('test mode opens every room and every villain, the final boss too', () async {
    final story = StoryRepository(InMemoryKeyValueStore());
    await story.load();
    story.testUnlock = true;
    final vm = PlayViewModel(story);
    expect(vm.quickOpponents.where((o) => o.chapter != null), hasLength(chapters.length));
    expect(vm.quickOpponents.every((o) => o.unlocked), isTrue);
    expect(story.unlocked(chapters.length - 1), isTrue);
  });

  testWidgets('7 quick taps on the home title toggle test mode', (tester) async {
    final app = await TestApp.create();
    await app.pump(tester, const HomeScreen());
    for (var i = 0; i < 7; i++) {
      await tester.tap(find.byKey(const Key('home_title')));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(app.story.testUnlock, isTrue);
    expect(find.text('وضع التجربة: كلشي مفتوح'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    for (var i = 0; i < 7; i++) {
      await tester.tap(find.byKey(const Key('home_title')));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(app.story.testUnlock, isFalse);
    await tester.pump(const Duration(seconds: 3));
  });
}
