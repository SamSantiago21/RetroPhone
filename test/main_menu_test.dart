import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:retro_phone/about/about_screen.dart';
import 'package:retro_phone/app.dart';
import 'package:retro_phone/apps/app_drawer.dart';
import 'package:retro_phone/home/soft_key_bar.dart';
import 'package:retro_phone/menu/main_menu.dart';
import 'package:retro_phone/theme/lcd_theme.dart';
import 'package:retro_phone/widgets/lcd_selectable_row.dart';

import 'support/fakes.dart';

Future<void> _pumpApp(
  WidgetTester tester, {
  required FakeClock clock,
  required FakeBatterySource battery,
  required FakeAppCatalog catalog,
  required FakeHomePressSource homePress,
  FakeFontLicenceSource? fontLicenceSource,
}) async {
  final licence = fontLicenceSource ?? FakeFontLicenceSource();
  tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
  tester.binding.platformDispatcher.onMetricsChanged?.call();
  addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
  addTearDown(battery.close);
  addTearDown(catalog.close);
  addTearDown(homePress.close);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    RetroPhoneApp(
      clock: clock,
      batterySource: battery,
      appCatalog: catalog,
      homePressSource: homePress,
      fontLicenceSource: licence,
    ),
  );
  await tester.pump();
}

Future<void> _flushAsync(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

Future<void> _disposeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

Future<void> _openMenu(WidgetTester tester) async {
  expect(find.byType(MainMenu), findsNothing);
  expect(find.text('Menu'), findsOneWidget);
  await tester.tap(find.text('Menu'));
  await _flushAsync(tester);
  expect(find.byType(MainMenu), findsOneWidget);
}

LcdSelectableRow _row(WidgetTester tester, MainMenuItem item) =>
    tester.widget<LcdSelectableRow>(find.byKey(MainMenu.itemKey(item)));

Color _rowBackground(WidgetTester tester, MainMenuItem item) {
  final container = tester.widget<Container>(
    find
        .descendant(
          of: find.byKey(MainMenu.itemKey(item)),
          matching: find.byType(Container),
        )
        .first,
  );
  return (container.decoration! as BoxDecoration).color!;
}

void main() {
  testWidgets(
    'clock Menu opens a numbered menu with Back softkey and single-tap items',
    (tester) async {
      final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
      final battery = FakeBatterySource();
      final catalog = FakeAppCatalog();
      final homePress = FakeHomePressSource();
      await _pumpApp(
        tester,
        clock: clock,
        battery: battery,
        catalog: catalog,
        homePress: homePress,
      );

      final clockBar = tester.widget<SoftKeyBar>(find.byType(SoftKeyBar));
      expect(clockBar.leftLabel, 'Menu');
      expect(clockBar.rightLabel, isNull);

      await _openMenu(tester);

      expect(find.text('MENU'), findsOneWidget);
      for (final item in MainMenuItem.values) {
        expect(find.text('${item.number}'), findsOneWidget);
        expect(find.text(item.label), findsOneWidget);
        expect(_row(tester, item).selected, isFalse);
      }

      final menuBar = tester.widget<SoftKeyBar>(find.byType(SoftKeyBar));
      expect(menuBar.leftLabel, isNull);
      expect(menuBar.rightLabel, 'Back');

      await tester.tap(find.text('Apps'));
      await _flushAsync(tester);
      expect(find.byType(AppDrawer), findsOneWidget);

      await _disposeApp(tester);
    },
  );

  testWidgets('pressing a menu row briefly inverts the LCD colours', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    final catalog = FakeAppCatalog();
    final homePress = FakeHomePressSource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      catalog: catalog,
      homePress: homePress,
    );

    await _openMenu(tester);
    expect(_rowBackground(tester, MainMenuItem.apps), LcdPalette.glass);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(MainMenu.itemKey(MainMenuItem.apps))),
    );
    await tester.pump();
    expect(_rowBackground(tester, MainMenuItem.apps), LcdPalette.ink);
    await gesture.cancel();
    await tester.pump();
    expect(_rowBackground(tester, MainMenuItem.apps), LcdPalette.glass);

    await _disposeApp(tester);
  });

  testWidgets('single tap opens Apps and About; Back returns one level', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    final catalog = FakeAppCatalog();
    final homePress = FakeHomePressSource();
    final licence = FakeFontLicenceSource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      catalog: catalog,
      homePress: homePress,
      fontLicenceSource: licence,
    );

    await _openMenu(tester);
    await tester.tap(find.text('Apps'));
    await _flushAsync(tester);
    expect(find.byType(AppDrawer), findsOneWidget);

    await tester.tap(find.text('Back'));
    await _flushAsync(tester);
    expect(find.byType(MainMenu), findsOneWidget);
    expect(_row(tester, MainMenuItem.apps).selected, isTrue);

    await tester.tap(find.text('About'));
    await _flushAsync(tester);
    expect(find.byType(AboutScreen), findsOneWidget);
    expect(licence.loadCount, 1);

    await tester.tap(find.text('Back'));
    await _flushAsync(tester);
    expect(find.byType(MainMenu), findsOneWidget);
    expect(_row(tester, MainMenuItem.about).selected, isTrue);

    await _disposeApp(tester);
  });

  testWidgets('Phone settings calls openSettings and returns home on success', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    final catalog = FakeAppCatalog()..holdSettings = true;
    final homePress = FakeHomePressSource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      catalog: catalog,
      homePress: homePress,
    );

    await _openMenu(tester);
    await tester.tap(find.text('Phone settings'));
    await _flushAsync(tester);
    expect(catalog.openSettingsCount, 1);
    expect(find.byType(MainMenu), findsOneWidget);

    catalog.completeNextSettings(true);
    await _flushAsync(tester);
    expect(find.byType(MainMenu), findsNothing);
    expect(find.text('Menu'), findsOneWidget);

    await _openMenu(tester);
    await tester.tap(find.text('Phone settings'));
    await _flushAsync(tester);
    catalog.completeNextSettings(false);
    await _flushAsync(tester);
    expect(find.byType(MainMenu), findsOneWidget);

    catalog
      ..holdSettings = false
      ..settingsError = StateError('settings failed');
    await tester.tap(find.text('Phone settings'));
    await _flushAsync(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(MainMenu), findsOneWidget);

    await _disposeApp(tester);
  });

  testWidgets('system Back goes up one level; Home returns to clock', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    final catalog = FakeAppCatalog();
    final homePress = FakeHomePressSource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      catalog: catalog,
      homePress: homePress,
    );

    await _openMenu(tester);
    await tester.tap(find.text('About'));
    await _flushAsync(tester);
    expect(find.byType(AboutScreen), findsOneWidget);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await _flushAsync(tester);
    expect(find.byType(MainMenu), findsOneWidget);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await _flushAsync(tester);
    expect(find.byType(MainMenu), findsNothing);
    expect(find.text('Menu'), findsOneWidget);

    await _openMenu(tester);
    await tester.tap(find.text('About'));
    await _flushAsync(tester);
    homePress.pressHome();
    await tester.pump();
    expect(find.byType(AboutScreen), findsNothing);
    expect(find.text('Menu'), findsOneWidget);

    await _disposeApp(tester);
  });
}
