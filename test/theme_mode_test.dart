import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:retro_phone/app.dart';
import 'package:retro_phone/home/home_screen.dart';
import 'package:retro_phone/settings/retro_settings.dart';
import 'package:retro_phone/settings/settings_screen.dart';
import 'package:retro_phone/theme/lcd_themes.dart';

import 'support/fakes.dart';

Future<void> _pumpApp(
  WidgetTester tester,
  RetroSettings settings, {
  Brightness deviceBrightness = Brightness.light,
}) async {
  tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
  tester.platformDispatcher.platformBrightnessTestValue = deviceBrightness;
  tester.binding.platformDispatcher.onMetricsChanged?.call();
  addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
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

Color _scaffoldBg(WidgetTester tester) =>
    tester.widget<Scaffold>(find.byKey(HomeScreen.screenKey)).backgroundColor!;

SystemUiOverlayStyle _systemStyle(WidgetTester tester) {
  final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
    find.descendant(
      of: find.byType(HomeScreen),
      matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
    ),
  );
  return region.value;
}

void main() {
  test('old saved JSON without themeMode defaults to auto and persists', () async {
    const legacyJson =
        '{"theme":"ember","textSize":"large","layout":"grid","essentials":[]}';
    final store = MemorySettingsStore(legacyJson);
    final loaded = RetroSettings(store: store);
    await loaded.load();
    expect(loaded.themeId, LcdThemeId.ember);
    expect(loaded.themeMode, LcdThemeMode.auto);
    expect(loaded.textSize, LcdTextSize.large);

    loaded.setThemeMode(LcdThemeMode.dark);
    await loaded.save();

    final reloaded = RetroSettings(store: store);
    await reloaded.load();
    expect(reloaded.themeMode, LcdThemeMode.dark);
  });

  testWidgets(
    'auto mode follows live device brightness and updates bar icons',
    (tester) async {
      final settings = RetroSettings(store: MemorySettingsStore())
        ..themeMode = LcdThemeMode.auto;
      final moss = LcdThemeSpec.of(LcdThemeId.moss);
      await _pumpApp(tester, settings, deviceBrightness: Brightness.light);

      expect(_scaffoldBg(tester), moss.glass);
      expect(_systemStyle(tester).statusBarIconBrightness, Brightness.dark);
      expect(
        _systemStyle(tester).systemNavigationBarIconBrightness,
        Brightness.dark,
      );

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      tester.binding.handlePlatformBrightnessChanged();
      await tester.pump();

      expect(_scaffoldBg(tester), moss.darkGlass);
      expect(_systemStyle(tester).statusBarIconBrightness, Brightness.light);
      expect(
        _systemStyle(tester).systemNavigationBarIconBrightness,
        Brightness.light,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('light and dark modes override device brightness', (
    tester,
  ) async {
    final settings = RetroSettings(store: MemorySettingsStore())
      ..themeMode = LcdThemeMode.light;
    final moss = LcdThemeSpec.of(LcdThemeId.moss);
    await _pumpApp(tester, settings, deviceBrightness: Brightness.dark);

    expect(_scaffoldBg(tester), moss.glass);
    expect(_systemStyle(tester).statusBarIconBrightness, Brightness.dark);

    settings.setThemeMode(LcdThemeMode.dark);
    await tester.pump();
    expect(_scaffoldBg(tester), moss.darkGlass);
    expect(_systemStyle(tester).statusBarIconBrightness, Brightness.light);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    tester.binding.handlePlatformBrightnessChanged();
    await tester.pump();
    expect(_scaffoldBg(tester), moss.darkGlass);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Settings places Mode directly below Theme and cycles on tap', (
    tester,
  ) async {
    final settings = RetroSettings(store: MemorySettingsStore());
    await _pumpApp(tester, settings);

    await tester.tap(find.text('Menu'));
    await tester.pump();
    await tester.tap(find.text('Settings'));
    await tester.pump();

    final themeIdx = SettingsRow.values.indexOf(SettingsRow.theme);
    final modeIdx = SettingsRow.values.indexOf(SettingsRow.mode);
    expect(modeIdx, themeIdx + 1);
    expect(find.text('Mode: Auto'), findsOneWidget);

    await tester.tap(find.byKey(SettingsScreen.rowKey(SettingsRow.mode)));
    await tester.pump();
    expect(settings.themeMode, LcdThemeMode.light);
    expect(find.text('Mode: Light'), findsOneWidget);

    await tester.tap(find.byKey(SettingsScreen.rowKey(SettingsRow.mode)));
    await tester.pump();
    expect(settings.themeMode, LcdThemeMode.dark);
    expect(find.text('Mode: Dark'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('app restarted in dark mode with auto launches dark', (
    tester,
  ) async {
    final store = MemorySettingsStore();
    final first = RetroSettings(store: store);
    await first.save();

    final second = RetroSettings(store: store);
    await second.load();
    await _pumpApp(tester, second, deviceBrightness: Brightness.dark);

    expect(_scaffoldBg(tester), LcdThemeSpec.of(LcdThemeId.moss).darkGlass);
    expect(_systemStyle(tester).statusBarIconBrightness, Brightness.light);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
