import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/ui/features/game/widgets/game_hud.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets('a rebuilt notice does not replay the last message', (tester) async {
    // e.g. the opening-roll notice, created again when the roll button disappears
    await tester.pumpWidget(_wrap(const NoticeLabel(text: 'أنت 2 والكمبيوتر 6', seq: 3)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('أنت 2 والكمبيوتر 6'), findsNothing);
  });

  testWidgets('a new message shows once, then fades', (tester) async {
    await tester.pumpWidget(_wrap(const NoticeLabel(text: null, seq: 0)));
    await tester.pumpWidget(_wrap(const NoticeLabel(text: 'جديد', seq: 1)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('جديد'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('جديد'), findsNothing);
  });
}
