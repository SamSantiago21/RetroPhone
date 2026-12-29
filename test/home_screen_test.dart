import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:retro_phone/app.dart';
import 'package:retro_phone/clock/clock_display.dart';
import 'package:retro_phone/home/home_screen.dart';
import 'package:retro_phone/theme/lcd_theme.dart';

import 'support/fakes.dart';

Future<void> _pumpApp(
  WidgetTester tester, {
  required FakeClock clock,
  required FakeBatterySource battery,
  bool use24HourFormat = true,
  FakeAppCatalog? appCatalog,
  FakeHomePressSource? homePressSource,
  FakeFontLicenceSource? fontLicenceSource,
}) async {
  final catalog = appCatalog ?? FakeAppCatalog();
  final homePress = homePressSource ?? FakeHomePressSource();
  final licence = fontLicenceSource ?? FakeFontLicenceSource();
  tester.platformDispatcher.alwaysUse24HourFormatTestValue = use24HourFormat;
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

Future<void> _disposeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

void main() {
  testWidgets('shows time, date and battery in the LCD style', (tester) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    await _pumpApp(tester, clock: clock, battery: battery);

    expect(find.text('NO SERVICE'), findsNothing);
    expect(find.text('14:05'), findsOneWidget);
    expect(find.text('TUE 29 DEC 2026'), findsOneWidget);
    expect(find.text('--%'), findsOneWidget);

    final scaffold = tester.widget<Scaffold>(find.byKey(HomeScreen.screenKey));
    expect(scaffold.backgroundColor, LcdPalette.glass);

    final timeText = tester.widget<Text>(find.byKey(ClockDisplay.timeKey));
    expect(timeText.style?.fontFamily, LcdTypography.pixelFontFamily);
    expect(timeText.style?.color, LcdPalette.ink);
    expect(timeText.textAlign, TextAlign.center);
    expect(
      find.ancestor(
        of: find.byType(ClockDisplay),
        matching: find.byType(Center),
      ),
      findsOneWidget,
    );

    battery.emit(78);
    await tester.pump();
    expect(find.text('78%'), findsOneWidget);
    expect(find.text('--%'), findsNothing);

    await _disposeApp(tester);
    expect(battery.activeListeners, 0);
  });

  testWidgets('follows the phone 24-hour setting', (tester) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      use24HourFormat: false,
    );

    expect(find.text('2:05 PM'), findsOneWidget);
    expect(find.text('14:05'), findsNothing);

    tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
    tester.binding.platformDispatcher.onMetricsChanged?.call();
    await tester.pump();
    expect(find.text('14:05'), findsOneWidget);
    expect(find.text('2:05 PM'), findsNothing);

    tester.platformDispatcher.alwaysUse24HourFormatTestValue = false;
    tester.binding.platformDispatcher.onMetricsChanged?.call();
    await tester.pump();
    expect(find.text('2:05 PM'), findsOneWidget);

    await _disposeApp(tester);
  });

  testWidgets('updates at minute boundaries and rolls over at midnight', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 31, 23, 59, 10));
    final battery = FakeBatterySource();
    await _pumpApp(tester, clock: clock, battery: battery);

    expect(find.text('23:59'), findsOneWidget);
    expect(find.text('THU 31 DEC 2026'), findsOneWidget);

    clock.advance(const Duration(seconds: 49));
    await tester.pump(const Duration(seconds: 49));
    expect(find.text('23:59'), findsOneWidget);
    expect(find.text('THU 31 DEC 2026'), findsOneWidget);

    clock.advance(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:00'), findsOneWidget);
    expect(find.text('FRI 1 JAN 2027'), findsOneWidget);

    clock.advance(const Duration(seconds: 59));
    await tester.pump(const Duration(seconds: 59));
    expect(find.text('00:00'), findsOneWidget);

    clock.advance(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:01'), findsOneWidget);

    await _disposeApp(tester);
  });

  testWidgets(
    'inactive keeps updates; hidden and paused stop them; resume does not duplicate',
    (tester) async {
      final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
      final battery = FakeBatterySource();
      await _pumpApp(tester, clock: clock, battery: battery);
      expect(battery.activeListeners, 1);
      expect(battery.listenCount, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(battery.activeListeners, 1);
      expect(battery.listenCount, 1);

      clock.advance(const Duration(seconds: 50));
      await tester.pump(const Duration(seconds: 50));
      expect(find.text('14:06'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(battery.activeListeners, 0);
      expect(battery.cancelCount, 1);

      clock.advance(const Duration(minutes: 2));
      await tester.pump(const Duration(minutes: 2));
      expect(find.text('14:06'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(battery.activeListeners, 0);
      expect(battery.cancelCount, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text('14:08'), findsOneWidget);
      expect(battery.activeListeners, 1);
      expect(battery.listenCount, 2);
      expect(battery.cancelCount, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(battery.activeListeners, 1);
      expect(battery.listenCount, 2);
      expect(battery.cancelCount, 1);

      clock.advance(const Duration(seconds: 60));
      await tester.pump(const Duration(seconds: 60));
      expect(find.text('14:09'), findsOneWidget);

      await _disposeApp(tester);
      expect(battery.activeListeners, 0);
      expect(battery.cancelCount, 2);
    },
  );

  testWidgets('keeps the last battery reading while resubscribing', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    await _pumpApp(tester, clock: clock, battery: battery);

    battery.emit(64);
    await tester.pump();
    expect(find.text('64%'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(battery.activeListeners, 0);
    expect(find.text('64%'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(battery.activeListeners, 1);
    expect(find.text('64%'), findsOneWidget);

    battery.emit(52);
    await tester.pump();
    expect(find.text('52%'), findsOneWidget);

    await _disposeApp(tester);
  });

  testWidgets('battery errors do not display 0% or clear an earlier reading', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    await _pumpApp(tester, clock: clock, battery: battery);

    expect(find.text('--%'), findsOneWidget);
    expect(find.text('0%'), findsNothing);

    battery.emitError();
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('--%'), findsOneWidget);
    expect(find.text('0%'), findsNothing);

    battery.emit(42);
    await tester.pump();
    expect(find.text('42%'), findsOneWidget);

    battery.emitError();
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('42%'), findsOneWidget);
    expect(find.text('0%'), findsNothing);

    await _disposeApp(tester);
  });

  testWidgets('system back is consumed and keeps the clock visible', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    await _pumpApp(tester, clock: clock, battery: battery);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('14:05'), findsOneWidget);

    await _disposeApp(tester);
  });
}
