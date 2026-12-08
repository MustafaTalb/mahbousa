// فيلم المقدمة: أول فتحة بس، حسب اللغة، تخطّي، ومن الإعدادات بأي وقت.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/domain/i18n/lang.dart';
import 'package:mahbousa/ui/features/home/views/home_screen.dart';
import 'package:mahbousa/ui/features/intro/views/intro_screen.dart';
import 'package:mahbousa/ui/features/settings/views/settings_screen.dart';

import 'helpers/harness.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

void main() {
  testWidgets('first run: Arabic film, skip goes home and is remembered', (tester) async {
    final app = await TestApp.create();
    expect(app.settings.introSeen, isFalse);
    await app.pump(tester, const IntroScreen(firstRun: true));
    expect(app.video.opened, <String>['assets/intro/intro_ar.mp4']);
    expect(find.byKey(const Key('fake_video')), findsOneWidget);
    await tester.tap(find.byKey(const Key('intro_skip')));
    await _settle(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(IntroScreen), findsNothing);
    expect(app.settings.introSeen, isTrue);
    expect(app.video.last!.disposed, isTrue);
    final again = SettingsRepository(app.store);
    await again.load();
    expect(again.introSeen, isTrue);
  });

  testWidgets('first run: the end of the film goes home', (tester) async {
    final app = await TestApp.create();
    await app.pump(tester, const IntroScreen(firstRun: true));
    app.video.last!.finish();
    await _settle(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(app.settings.introSeen, isTrue);
  });

  testWidgets('English text plays the English film', (tester) async {
    final app = await TestApp.create(lang: Lang.en);
    await app.pump(tester, const IntroScreen(firstRun: true));
    expect(app.video.opened, <String>['assets/intro/intro_en.mp4']);
    expect(find.text('Skip'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(app.video.last!.paused, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(app.video.last!.paused, isFalse);
  });

  testWidgets('settings: watch the film again, then back to settings', (tester) async {
    final app = await TestApp.create();
    app.settings.introSeen = true;
    await app.pump(tester, const SettingsScreen());
    await tester.scrollUntilVisible(find.byKey(const Key('settings_intro')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('settings_intro')));
    await _settle(tester);
    expect(find.byType(IntroScreen), findsOneWidget);
    expect(app.video.opened, <String>['assets/intro/intro_ar.mp4']);
    app.video.last!.finish();
    await _settle(tester);
    expect(find.byType(IntroScreen), findsNothing);
    expect(find.byType(SettingsScreen), findsOneWidget);
  });
}
