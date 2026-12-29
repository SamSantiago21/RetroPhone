import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:retro_phone/app.dart';
import 'package:retro_phone/apps/app_drawer.dart';
import 'package:retro_phone/apps/app_entry.dart';
import 'package:retro_phone/apps/app_options_screen.dart';
import 'package:retro_phone/apps/rename_screen.dart';
import 'package:retro_phone/settings/retro_settings.dart';

import 'support/fakes.dart';

const _calendar = AppEntry(
  label: 'Calendar',
  packageName: 'com.example.calendar',
  activityName: '.Main',
);
const _maps = AppEntry(
  label: 'Maps',
  packageName: 'com.example.maps',
  activityName: '.Main',
);

Future<void> _pumpApp(WidgetTester tester, RetroSettings settings) async {
  tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
  tester.binding.platformDispatcher.onMetricsChanged?.call();
  addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
  await tester.pumpWidget(
    RetroPhoneApp(
      clock: FakeClock(DateTime(2026, 12, 29, 14, 5, 10)),
      batterySource: FakeBatterySource(),
      appCatalog: FakeAppCatalog(apps: const [_calendar, _maps]),
      homePressSource: FakeHomePressSource(),
      fontLicenceSource: FakeFontLicenceSource(),
      settings: settings..pauseEnabled = false,
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

Future<void> _openDrawer(WidgetTester tester) async {
  await tester.tap(find.text('Menu'));
  await tester.pump();
  await tester.tap(find.text('Apps'));
  await tester.pump();
  await tester.tap(find.text('Apps'));
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

Key _rowKey(AppEntry app) => ValueKey<String>('app-row-${app.id}');

Future<void> _openOptions(
  WidgetTester tester,
  AppEntry app, {
  bool viaSearch = false,
}) async {
  if (viaSearch) {
    await tester.enterText(find.byKey(AppDrawer.searchKey), 'map');
    await tester.pump();
  }
  await tester.longPress(find.byKey(_rowKey(app)));
  await tester.pump();
  await tester.pump();
}

Future<void> _tapOptionTwice(WidgetTester tester, AppOption option) async {
  await tester.tap(find.byKey(AppOptionsScreen.rowKey(option)));
  await tester.pump();
  await tester.tap(find.byKey(AppOptionsScreen.rowKey(option)));
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('hidden apps leave the list but search finds and labels them', (
    tester,
  ) async {
    final settings = RetroSettings(store: MemorySettingsStore())
      ..hiddenIds = {_maps.id};
    await _pumpApp(tester, settings);
    await _openDrawer(tester);

    expect(find.text('Calendar'), findsOneWidget);
    expect(find.textContaining('Maps'), findsNothing);

    await tester.enterText(find.byKey(AppDrawer.searchKey), 'map');
    await tester.pump();
    expect(find.textContaining('(HIDDEN)'), findsOneWidget);
    expect(find.textContaining('Maps'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('hide via long-press options removes the app', (tester) async {
    final settings = RetroSettings(store: MemorySettingsStore());
    await _pumpApp(tester, settings);
    await _openDrawer(tester);

    await _openOptions(tester, _calendar);
    expect(find.byType(AppOptionsScreen), findsOneWidget);
    await _tapOptionTwice(tester, AppOption.toggleHidden);

    expect(settings.isHidden(_calendar.id), isTrue);
    expect(find.text('Calendar'), findsNothing);
    expect(find.text('Maps'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('unhide via options restores a hidden app', (tester) async {
    final settings = RetroSettings(store: MemorySettingsStore())
      ..hiddenIds = {_maps.id};
    await _pumpApp(tester, settings);
    await _openDrawer(tester);

    await _openOptions(tester, _maps, viaSearch: true);
    expect(
      find.byKey(AppOptionsScreen.rowKey(AppOption.toggleHidden)),
      findsOneWidget,
    );
    // The toggle row is labelled Unhide for a hidden app.
    expect(find.text('Unhide'), findsOneWidget);
    await _tapOptionTwice(tester, AppOption.toggleHidden);

    expect(settings.isHidden(_maps.id), isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('rename via options changes the displayed label', (tester) async {
    final settings = RetroSettings(store: MemorySettingsStore());
    await _pumpApp(tester, settings);
    await _openDrawer(tester);

    await _openOptions(tester, _maps);
    await _tapOptionTwice(tester, AppOption.rename);
    expect(find.byType(RenameScreen), findsOneWidget);

    await tester.enterText(find.byKey(RenameScreen.fieldKey), 'Atlas');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump();

    expect(settings.displayLabel(_maps), 'Atlas');
    expect(find.text('Atlas'), findsOneWidget);
    expect(find.text('Maps'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('missing essential is pruned safely on load', (tester) async {
    final settings = RetroSettings(store: MemorySettingsStore())
      ..essentialIds = [_maps.id, 'com.gone/.Main'];
    await _pumpApp(tester, settings);
    await tester.pump();
    await tester.pump();

    expect(settings.essentialIds, [_maps.id]);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('settings hide/rename helpers round-trip through storage', () async {
    final store = MemorySettingsStore();
    final first = RetroSettings(store: store);
    await first.load();
    first.setHidden(_maps.id, true);
    first.setDisplayLabel(_maps.id, 'Atlas');
    await first.save();

    final second = RetroSettings(store: store);
    await second.load();
    expect(second.isHidden(_maps.id), isTrue);
    expect(second.displayLabel(_maps), 'Atlas');

    second.setDisplayLabel(_maps.id, '');
    expect(second.displayLabel(_maps), 'Maps');
  });
}
