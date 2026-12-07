import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/data/services/key_value_store.dart';
import 'package:mahbousa/domain/achievements/achievement.dart';
import 'package:mahbousa/domain/i18n/lang.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/scenes.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/home/views/home_screen.dart';
import 'package:mahbousa/ui/features/settings/views/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/harness.dart';

final _arabic = RegExp('[؀-ۿ]');

void _english(String s, String what) {
  expect(s.trim(), isNotEmpty, reason: what);
  expect(_arabic.hasMatch(s), isFalse, reason: '$what: "$s"');
}

void main() {
  test('text language: English by default, the choice is saved', () async {
    final store = InMemoryKeyValueStore();
    final s = SettingsRepository(store);
    await s.load();
    expect(s.textLang, Lang.en);
    s.textLang = Lang.ar;
    final again = SettingsRepository(store);
    await again.load();
    expect(again.textLang, Lang.ar);
  });

  test('every name, chapter, scene, achievement and board has English text', () {
    for (final c in <Character>[...characters, robot, shaitan, ...villains]) {
      _english(c.name.en, '${c.id} name');
      _english(c.desc.en, '${c.id} desc');
    }
    for (final ch in chapters) {
      _english(ch.room.en, '${ch.id} room');
      _english(ch.intro.en, '${ch.id} intro');
    }
    for (final c in Curse.values) {
      _english(curseName(c, Lang.en), '$c');
      _english(curseDesc(c, Lang.en), '$c desc');
    }
    for (final sc in allScenes) {
      for (final p in sc.panels) {
        _english(p.text.en, p.image);
      }
    }
    for (final a in Achievement.values) {
      _english(a.title.en, a.name);
      _english(a.desc.en, a.name);
    }
    for (final t in allThemes) {
      _english(t.nameEn, t.name);
      _english(t.subtitleEn, t.name);
    }
  });

  test('every character line has English text', () {
    final data =
        jsonDecode(File('assets/data/lines.json').readAsStringSync()) as Map<String, dynamic>;
    for (final l in (data['lines'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      _english((l['text_en'] as String?) ?? '', l['id'] as String);
    }
  });

  testWidgets('the app speaks English left to right, and Arabic from settings', (tester) async {
    final app = await TestApp.create(lang: Lang.en);
    await app.pump(tester, const HomeScreen());
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Play'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('Play'))), TextDirection.ltr);

    await app.pump(tester, const SettingsScreen());
    expect(find.text('Text language'), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings_lang_ar')));
    await tester.pump();
    expect(app.settings.textLang, Lang.ar);
    expect(find.text('لغة الكتابة'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('لغة الكتابة'))), TextDirection.rtl);
  });
}
