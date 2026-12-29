import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:retro_phone/app.dart';
import 'package:retro_phone/menu/main_menu.dart';
import 'package:retro_phone/settings/retro_settings.dart';
import 'package:retro_phone/settings/settings_screen.dart';
import 'package:retro_phone/widgets/lcd_screen.dart';

import 'support/fakes.dart';

Future<void> _pumpApp(WidgetTester tester, RetroSettings settings) async {
  tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
  tester.binding.platformDispatcher.onMetricsChanged?.call();
  addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
  await tester.pumpWidget(
    RetroPhoneApp(
      clock: FakeClock(DateTime(2026, 12, 29, 14, 5, 10)),
      batterySource: FakeBatterySource(),
      appCatalog: FakeAppCatalog(),
      homePressSource: FakeHomePressSource(),
      fontLicenceSource: FakeFontLicenceSource(),
      settings: settings,
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('menu is numbered 1-4 including Settings', (tester) async {
    final settings = RetroSettings(store: MemorySettingsStore());
    await _pumpApp(tester, settings);

    await tester.tap(find.text('Menu'));
    await tester.pump();

    expect(MainMenuItem.values.map((item) => item.number), [1, 2, 3, 4]);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('MENU'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.byKey(LcdScreen.statusKey), findsOneWidget);
    expect(find.byKey(LcdScreen.titleKey), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Settings opens from menu and Back returns with highlight', (
    tester,
  ) async {
    final settings = RetroSettings(store: MemorySettingsStore());
    await _pumpApp(tester, settings);

    await tester.tap(find.text('Menu'));
    await tester.pump();
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.byType(SettingsScreen), findsNothing);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.byType(SettingsScreen), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pump();
    expect(find.byType(SettingsScreen), findsNothing);
    expect(find.byType(MainMenu), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
