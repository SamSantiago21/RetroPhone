import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:retro_phone/pause/pause_screen.dart';
import 'package:retro_phone/pause/t9_keypad.dart';
import 'package:retro_phone/theme/lcd_theme.dart';

Future<void> _pump(
  WidgetTester tester, {
  required String code,
  Duration wait = Duration.zero,
  required VoidCallback onPassed,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildLcdTheme(),
      home: Scaffold(
        body: PauseScreen(
          code: code,
          wait: wait,
          onPassed: onPassed,
          onCancel: () {},
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _type(WidgetTester tester, String digits) async {
  for (final digit in digits.split('')) {
    await tester.tap(find.byKey(T9Keypad.digitKey(digit)));
    await tester.pump();
  }
}

void main() {
  testWidgets('correct code on the keypad passes', (tester) async {
    var passed = 0;
    await _pump(tester, code: '1234', onPassed: () => passed++);

    await _type(tester, '12');
    expect(passed, 0);
    await _type(tester, '34');
    expect(passed, 1);

    expect(tester.takeException(), isNull);
  });

  testWidgets('wrong code shows a message and clears entry', (tester) async {
    var passed = 0;
    await _pump(tester, code: '1234', onPassed: () => passed++);

    await _type(tester, '9999');
    expect(passed, 0);
    expect(find.byKey(PauseScreen.messageKey), findsOneWidget);
    expect(find.text('WRONG CODE'), findsOneWidget);

    await _type(tester, '1234');
    expect(passed, 1);
  });

  testWidgets('keys stay inactive during the wait, then activate', (
    tester,
  ) async {
    var passed = 0;
    await _pump(
      tester,
      code: '1234',
      wait: const Duration(seconds: 2),
      onPassed: () => passed++,
    );

    expect(find.byKey(PauseScreen.waitKey), findsOneWidget);
    await tester.tap(find.byKey(T9Keypad.digitKey('1')));
    await tester.pump();
    expect(passed, 0);
    expect(find.text('-'), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.byKey(PauseScreen.waitKey), findsNothing);

    await _type(tester, '1234');
    expect(passed, 1);
  });

  testWidgets('delete and clear edit the entry', (tester) async {
    var passed = 0;
    await _pump(tester, code: '1234', onPassed: () => passed++);

    await _type(tester, '19');
    await tester.tap(find.byKey(T9Keypad.deleteKey));
    await tester.pump();
    await _type(tester, '234');
    expect(passed, 1);
  });
}
