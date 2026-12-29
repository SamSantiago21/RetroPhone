import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:retro_phone/app.dart';
import 'package:retro_phone/apps/app_entry.dart';
import 'package:retro_phone/pause/pause_screen.dart';
import 'package:retro_phone/pause/t9_keypad.dart';
import 'package:retro_phone/settings/retro_settings.dart';

import 'support/fakes.dart';

const _maps = AppEntry(
  label: 'Maps',
  packageName: 'com.example.maps',
  activityName: '.Main',
);

Future<FakeAppCatalog> _pumpApp(
  WidgetTester tester,
  RetroSettings settings,
) async {
  tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
  tester.binding.platformDispatcher.onMetricsChanged?.call();
  addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
  final catalog = FakeAppCatalog(apps: const [_maps]);
  await tester.pumpWidget(
    RetroPhoneApp(
      clock: FakeClock(DateTime(2026, 12, 29, 14, 5, 10)),
      batterySource: FakeBatterySource(),
      appCatalog: catalog,
      homePressSource: FakeHomePressSource(),
      fontLicenceSource: FakeFontLicenceSource(),
      settings: settings,
      pauseRandom: Random(42),
    ),
  );
  await tester.pump();
  await tester.pump();
  return catalog;
}

Future<void> _openDrawer(WidgetTester tester) async {
  await tester.tap(find.text('Menu'));
  await tester.pump();
  await tester.tap(find.text('Apps'));
  await tester.pump();
  await tester.tap(find.text('Apps'));
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('non-essential drawer app requires the pause code', (
    tester,
  ) async {
    final settings = RetroSettings(store: MemorySettingsStore())
      ..pauseWaitEnabled = false;
    final catalog = await _pumpApp(tester, settings);
    await _openDrawer(tester);

    await tester.tap(find.text('Maps'));
    await tester.pump();
    await tester.tap(find.text('Maps'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(PauseScreen), findsOneWidget);
    expect(catalog.launchedApps, isEmpty);

    final code = tester.widget<Text>(find.byKey(PauseScreen.codeKey)).data!;
    for (final digit in code.split('')) {
      await tester.tap(find.byKey(T9Keypad.digitKey(digit)));
      await tester.pump();
    }
    await tester.pump();
    await tester.pump();

    expect(catalog.launchedApps.map((app) => app.id), [_maps.id]);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('essential drawer app launches without pause', (tester) async {
    final settings = RetroSettings(store: MemorySettingsStore())
      ..essentialIds = [_maps.id];
    final catalog = await _pumpApp(tester, settings);
    await _openDrawer(tester);

    await tester.tap(find.text('Maps'));
    await tester.pump();
    await tester.tap(find.text('Maps'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(PauseScreen), findsNothing);
    expect(catalog.launchedApps.map((app) => app.id), [_maps.id]);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Back from pause returns to the app drawer', (tester) async {
    final settings = RetroSettings(store: MemorySettingsStore())
      ..pauseWaitEnabled = false;
    final catalog = await _pumpApp(tester, settings);
    await _openDrawer(tester);

    await tester.tap(find.text('Maps'));
    await tester.pump();
    await tester.tap(find.text('Maps'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(PauseScreen), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(PauseScreen), findsNothing);
    expect(catalog.launchedApps, isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
