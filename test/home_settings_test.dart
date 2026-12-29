import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:retro_phone/app.dart';
import 'package:retro_phone/apps/app_entry.dart';
import 'package:retro_phone/home/essential_icon.dart';
import 'package:retro_phone/home/home_screen.dart';
import 'package:retro_phone/settings/essentials_screen.dart';
import 'package:retro_phone/settings/retro_settings.dart';
import 'package:retro_phone/settings/settings_screen.dart';
import 'package:retro_phone/theme/lcd_themes.dart';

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

Future<FakeAppCatalog> _pumpApp(
  WidgetTester tester,
  RetroSettings settings,
) async {
  tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
  tester.binding.platformDispatcher.onMetricsChanged?.call();
  addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
  final catalog = FakeAppCatalog(apps: const [_calendar, _maps]);
  await tester.pumpWidget(
    RetroPhoneApp(
      clock: FakeClock(DateTime(2026, 12, 29, 14, 5, 10)),
      batterySource: FakeBatterySource(),
      appCatalog: catalog,
      homePressSource: FakeHomePressSource(),
      fontLicenceSource: FakeFontLicenceSource(),
      settings: settings,
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump();
  return catalog;
}

void main() {
  testWidgets('home with zero essentials shows no hint or placeholder', (
    tester,
  ) async {
    final settings = RetroSettings(store: MemorySettingsStore());
    await _pumpApp(tester, settings);

    expect(find.textContaining('ESSENTIALS'), findsNothing);
    expect(find.byKey(HomeScreen.noEssentialsKey), findsNothing);
    expect(find.byKey(HomeScreen.essentialsListKey), findsNothing);
    expect(find.byKey(HomeScreen.essentialsGridKey), findsNothing);
    expect(find.text('Menu'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('settings persist through the store and reload', () async {
    final store = MemorySettingsStore();
    final first = RetroSettings(store: store);
    await first.load();
    first.setTheme(LcdThemeId.ember);
    first.cycleTextSize();
    first.toggleEssential(_maps.id);
    first.toggleEssential(_calendar.id);
    await first.save();

    final second = RetroSettings(store: store);
    await second.load();
    expect(second.themeId, LcdThemeId.ember);
    expect(second.textSize, LcdTextSize.large);
    expect(second.essentialIds, [_maps.id, _calendar.id]);
  });

  test(
    'essentials storage is ordered, deduplicated, unbounded, and movable',
    () async {
      final store = MemorySettingsStore();
      final settings = RetroSettings(store: store);
      for (var i = 0; i < 12; i++) {
        settings.addEssential('pkg$i/.Main');
      }
      settings.addEssential('pkg0/.Main'); // duplicate ignored
      expect(settings.getEssentials(), hasLength(12));
      expect(settings.essentialIds.first, 'pkg0/.Main');
      expect(settings.essentialIds.last, 'pkg11/.Main');

      settings.moveEssential(0, 2);
      expect(settings.essentialIds.take(3).toList(), [
        'pkg1/.Main',
        'pkg2/.Main',
        'pkg0/.Main',
      ]);

      settings.removeEssential('pkg2/.Main');
      expect(settings.getEssentials(), hasLength(11));
      expect(settings.isEssential('pkg2/.Main'), isFalse);

      settings.toggleEssential('pkg0/.Main');
      expect(settings.isEssential('pkg0/.Main'), isFalse);
      settings.toggleEssential('pkg0/.Main');
      expect(settings.essentialIds.last, 'pkg0/.Main');

      await settings.save();
      final reloaded = RetroSettings(store: store);
      await reloaded.load();
      expect(reloaded.getEssentials(), settings.getEssentials());

      final changed = reloaded.pruneEssentials({'pkg1/.Main', 'pkg0/.Main'});
      expect(changed, isTrue);
      expect(reloaded.getEssentials(), ['pkg1/.Main', 'pkg0/.Main']);
    },
  );

  testWidgets(
    'home shows essentials in chosen order and launches on single tap',
    (tester) async {
      final settings = RetroSettings(store: MemorySettingsStore());
      settings.essentialIds = [_maps.id, _calendar.id];
      final catalog = await _pumpApp(tester, settings);

      expect(find.byKey(HomeScreen.essentialsListKey), findsOneWidget);
      expect(find.text('Maps'), findsOneWidget);
      expect(find.text('Calendar'), findsOneWidget);
      // List view has no numbers.
      expect(find.text('1'), findsNothing);

      final mapsTop = tester.getTopLeft(find.text('Maps')).dy;
      final calendarTop = tester.getTopLeft(find.text('Calendar')).dy;
      expect(mapsTop, lessThan(calendarTop));

      await tester.tap(find.text('Maps'));
      await tester.pump();
      await tester.pump();
      expect(catalog.launchedApps.map((app) => app.id), [_maps.id]);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('missing essential launch prunes safely without crashing', (
    tester,
  ) async {
    final settings = RetroSettings(store: MemorySettingsStore())
      ..essentialIds = [_maps.id];
    final catalog = FakeAppCatalog(apps: const [_maps], launchResult: false);
    tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
    tester.binding.platformDispatcher.onMetricsChanged?.call();
    addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);

    await tester.pumpWidget(
      RetroPhoneApp(
        clock: FakeClock(DateTime(2026, 12, 29, 14, 5, 10)),
        batterySource: FakeBatterySource(),
        appCatalog: catalog,
        homePressSource: FakeHomePressSource(),
        fontLicenceSource: FakeFontLicenceSource(),
        settings: settings,
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Maps'));
    await tester.pump();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(settings.essentialIds, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'long press on Home essential allows move down, move up, remove',
    (tester) async {
      final settings = RetroSettings(store: MemorySettingsStore())
        ..essentialIds = [_maps.id, _calendar.id];
      await _pumpApp(tester, settings);

      await tester.longPress(find.text('Maps'));
      await tester.pump();
      expect(find.byKey(const Key('essential-action-up')), findsNothing);
      await tester.tap(find.byKey(const Key('essential-action-down')));
      await tester.pump();
      expect(settings.essentialIds, [_calendar.id, _maps.id]);

      await tester.longPress(find.text('Maps'));
      await tester.pump();
      expect(find.byKey(const Key('essential-action-down')), findsNothing);
      await tester.tap(find.byKey(const Key('essential-action-up')));
      await tester.pump();
      expect(settings.essentialIds, [_maps.id, _calendar.id]);

      await tester.longPress(find.text('Maps'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('essential-action-remove')));
      await tester.pump();
      expect(settings.essentialIds, [_calendar.id]);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('grid layout is 4 columns with pixel icons at every text size', (
    tester,
  ) async {
    for (final textSize in LcdTextSize.values) {
      final settings = RetroSettings(store: MemorySettingsStore())
        ..essentialIds = [_calendar.id, _maps.id]
        ..layout = LcdLayout.grid
        ..textSize = textSize;
      await _pumpApp(tester, settings);

      final grid = tester.widget<GridView>(
        find.byKey(HomeScreen.essentialsGridKey),
      );
      final delegate =
          grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, 4);
      expect(find.byType(EssentialIcon), findsNWidgets(2));
      expect(find.text('Calendar'), findsOneWidget);
      expect(find.text('Maps'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('12 essentials scroll on Home list', (tester) async {
    final apps = List.generate(
      12,
      (i) => AppEntry(
        label: 'App ${i + 1}',
        packageName: 'com.example.app$i',
        activityName: '.Main',
      ),
    );
    final settings = RetroSettings(store: MemorySettingsStore())
      ..essentialIds = apps.map((a) => a.id).toList();
    tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
    tester.binding.platformDispatcher.onMetricsChanged?.call();
    addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);

    await tester.pumpWidget(
      RetroPhoneApp(
        clock: FakeClock(DateTime(2026, 12, 29, 14, 5, 10)),
        batterySource: FakeBatterySource(),
        appCatalog: FakeAppCatalog(apps: apps),
        homePressSource: FakeHomePressSource(),
        fontLicenceSource: FakeFontLicenceSource(),
        settings: settings,
      ),
    );
    await tester.pump();
    await tester.pump();

    final scrollable = find.descendant(
      of: find.byKey(HomeScreen.essentialsListKey),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('App 12'),
      200,
      scrollable: scrollable,
    );
    expect(find.text('App 12'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('EssentialIcon bitmaps are deterministic and non-empty', () {
    final a = EssentialIcon.bitmapFor(_calendar.id);
    final b = EssentialIcon.bitmapFor(_calendar.id);
    expect(a, b);
    expect(a, hasLength(EssentialIcon.gridSize * EssentialIcon.gridSize));
    expect(a.where((cell) => cell).length, greaterThanOrEqualTo(5));
  });

  testWidgets('empty catalog does not loop home essential reloads', (
    tester,
  ) async {
    final settings = RetroSettings(store: MemorySettingsStore())
      ..essentialIds = [_calendar.id];
    final catalog = FakeAppCatalog(apps: const []);
    tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
    tester.binding.platformDispatcher.onMetricsChanged?.call();
    addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);

    await tester.pumpWidget(
      RetroPhoneApp(
        clock: FakeClock(DateTime(2026, 12, 29, 14, 5, 10)),
        batterySource: FakeBatterySource(),
        appCatalog: catalog,
        homePressSource: FakeHomePressSource(),
        fontLicenceSource: FakeFontLicenceSource(),
        settings: settings,
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(catalog.loadCount, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Settings cycles theme, text size and layout', (tester) async {
    final settings = RetroSettings(store: MemorySettingsStore());
    await _pumpApp(tester, settings);

    await tester.tap(find.text('Menu'));
    await tester.pump();
    await tester.tap(find.text('Settings'));
    await tester.pump();

    await tester.tap(find.byKey(SettingsScreen.rowKey(SettingsRow.theme)));
    await tester.pump();
    expect(settings.themeId, LcdThemeId.ember);
    await tester.tap(find.byKey(SettingsScreen.rowKey(SettingsRow.textSize)));
    await tester.pump();
    expect(settings.textSize, LcdTextSize.large);
    await tester.tap(find.byKey(SettingsScreen.rowKey(SettingsRow.layout)));
    await tester.pump();
    expect(settings.layout, LcdLayout.grid);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('essentials picker toggles apps via single tap with checkbox', (
    tester,
  ) async {
    final settings = RetroSettings(store: MemorySettingsStore());
    await _pumpApp(tester, settings);

    await tester.tap(find.text('Menu'));
    await tester.pump();
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.tap(find.textContaining('Essentials'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(EssentialsScreen), findsOneWidget);
    expect(find.byKey(EssentialsScreen.checkboxKey(_maps.id)), findsOneWidget);

    await tester.tap(find.text('Maps'));
    await tester.pump();
    expect(settings.essentialIds, [_maps.id]);

    await tester.tap(find.text('Maps'));
    await tester.pump();
    expect(settings.essentialIds, isEmpty);

    await tester.tap(find.text('Maps'));
    await tester.pump();
    expect(settings.essentialIds, [_maps.id]);

    await tester.tap(find.text('Back'));
    await tester.pump();
    expect(find.textContaining('Essentials: 1'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
