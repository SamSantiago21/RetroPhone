import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:retro_phone/app.dart';
import 'package:retro_phone/about/about_screen.dart';
import 'package:retro_phone/apps/app_drawer.dart';
import 'package:retro_phone/apps/app_entry.dart';
import 'package:retro_phone/home/home_screen.dart';
import 'package:retro_phone/home/soft_key_bar.dart';
import 'package:retro_phone/menu/main_menu.dart';
import 'package:retro_phone/settings/retro_settings.dart';
import 'package:retro_phone/theme/lcd_theme.dart';
import 'package:retro_phone/widgets/lcd_selectable_row.dart';

import 'support/fakes.dart';

const AppEntry _calendar = AppEntry(
  label: 'Calendar',
  packageName: 'com.example.calendar',
  activityName: 'com.example.calendar.Main',
);

const AppEntry _camera = AppEntry(
  label: 'Camera',
  packageName: 'com.example.camera',
  activityName: 'com.example.camera.Main',
);

const AppEntry _maps = AppEntry(
  label: 'Maps',
  packageName: 'com.example.maps',
  activityName: 'com.example.maps.Main',
);

const AppEntry _settings = AppEntry(
  label: 'Settings',
  packageName: 'com.android.settings',
);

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
      // Drawer launch mechanics are tested here without the pause gate;
      // the gate itself is covered by pause_integration_test.dart.
      settings: RetroSettings(store: MemorySettingsStore())
        ..pauseEnabled = false,
    ),
  );
  await tester.pump();
}

Future<void> _disposeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

Future<void> _flushAsync(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

Future<void> _openDrawer(WidgetTester tester) async {
  if (find.text('Menu').evaluate().isNotEmpty) {
    expect(find.byType(MainMenu), findsNothing);
    await tester.tap(find.text('Menu'));
    await _flushAsync(tester);
  }
  expect(find.byType(MainMenu), findsOneWidget);
  await tester.tap(find.text('Apps'));
  await tester.pump();
  if (find.byType(AppDrawer).evaluate().isEmpty) {
    await tester.tap(find.text('Select'));
  }
  await _flushAsync(tester);
  expect(find.byType(AppDrawer), findsOneWidget);
}

Finder _appRow(AppEntry app) =>
    find.byKey(ValueKey<String>('app-row-${app.id}'));

LcdSelectableRow _rowWidget(WidgetTester tester, AppEntry app) =>
    tester.widget<LcdSelectableRow>(_appRow(app));

Color _rowBackground(WidgetTester tester, AppEntry app) {
  final container = tester.widget<Container>(
    find.descendant(of: _appRow(app), matching: find.byType(Container)).first,
  );
  return (container.decoration! as BoxDecoration).color!;
}

Color? _labelColor(WidgetTester tester, String label) =>
    tester.widget<Text>(find.text(label)).style?.color;

void main() {
  testWidgets('Menu shows a lazily built A-Z list including Settings', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    final catalog = FakeAppCatalog(
      apps: const [
        _settings,
        _maps,
        AppEntry(
          label: 'calendar',
          packageName: 'com.example.calendar',
          activityName: 'com.example.calendar.Main',
        ),
        AppEntry(
          label: 'Clock',
          packageName: 'com.example.clock',
          activityName: 'com.example.clock.Main',
        ),
      ],
    );
    final homePress = FakeHomePressSource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      catalog: catalog,
      homePress: homePress,
    );

    expect(find.byType(AppDrawer), findsNothing);
    expect(find.byKey(AppDrawer.searchKey), findsNothing);

    await _openDrawer(tester);

    expect(find.byType(AppDrawer), findsOneWidget);
    expect(find.text('Menu'), findsNothing);
    expect(find.text('Back'), findsOneWidget);
    expect(find.text('Select'), findsOneWidget);
    expect(catalog.loadCount, 1);
    expect(catalog.activeChangeListeners, 1);

    final search = tester.widget<TextField>(find.byKey(AppDrawer.searchKey));
    expect(search.decoration?.hintText, 'SEARCH');
    expect(search.autofocus, isFalse);
    expect(search.enableSuggestions, isFalse);
    expect(search.autocorrect, isFalse);

    final list = tester.widget<ListView>(find.byKey(AppDrawer.listKey));
    expect(list.childrenDelegate, isA<SliverChildBuilderDelegate>());
    expect(find.text('calendar'), findsOneWidget);
    expect(find.text('Clock'), findsOneWidget);
    expect(find.text('Maps'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    final positions = [
      tester.getTopLeft(find.text('calendar')).dy,
      tester.getTopLeft(find.text('Clock')).dy,
      tester.getTopLeft(find.text('Maps')).dy,
      tester.getTopLeft(find.text('Settings')).dy,
    ];
    for (var index = 1; index < positions.length; index++) {
      expect(positions[index], greaterThan(positions[index - 1]));
    }

    await _disposeApp(tester);
  });

  testWidgets('long app lists are built lazily and scroll to the end', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    final apps = List<AppEntry>.generate(120, (index) {
      final number = (index + 1).toString().padLeft(3, '0');
      return AppEntry(
        label: 'App $number',
        packageName: 'com.example.app$number',
        activityName: 'com.example.app$number.Main',
      );
    });
    final catalog = FakeAppCatalog(apps: apps);
    final homePress = FakeHomePressSource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      catalog: catalog,
      homePress: homePress,
    );

    await _openDrawer(tester);

    expect(find.text('App 001'), findsOneWidget);
    expect(find.text('App 120'), findsNothing);
    expect(
      find.byKey(const ValueKey('app-row-com.example.app120/.Main')),
      findsNothing,
    );

    final list = tester.widget<ListView>(find.byKey(AppDrawer.listKey));
    expect(list.childrenDelegate, isA<SliverChildBuilderDelegate>());

    final scrollable = find.descendant(
      of: find.byKey(AppDrawer.listKey),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('App 120'),
      400,
      scrollable: scrollable,
    );

    expect(find.text('App 120'), findsOneWidget);
    expect(find.text('App 001'), findsNothing);

    await _disposeApp(tester);
  });

  testWidgets('search filters case-insensitively, shows empty, and resets', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    final catalog = FakeAppCatalog(apps: const [_calendar, _camera, _settings]);
    final homePress = FakeHomePressSource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      catalog: catalog,
      homePress: homePress,
    );

    await _openDrawer(tester);
    final search = find.byKey(AppDrawer.searchKey);

    await tester.enterText(search, 'cam');
    await tester.pump();
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Calendar'), findsNothing);
    expect(find.text('Settings'), findsNothing);

    await tester.enterText(search, '  SET  ');
    await tester.pump();
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Camera'), findsNothing);

    await tester.enterText(search, 'zzz');
    await tester.pump();
    expect(find.byKey(AppDrawer.emptyKey), findsOneWidget);
    expect(find.text('NO APPS FOUND'), findsOneWidget);
    expect(find.byKey(AppDrawer.listKey), findsNothing);

    await tester.enterText(search, '');
    await tester.pump();
    expect(find.text('Calendar'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await tester.enterText(search, 'cam');
    await tester.pump();
    await tester.tap(find.text('Back'));
    await _flushAsync(tester);

    expect(find.byType(AppDrawer), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(MainMenu), findsOneWidget);
    expect(find.text('14:05'), findsOneWidget);
    expect(
      tester
          .widget<LcdSelectableRow>(
            find.byKey(MainMenu.itemKey(MainMenuItem.apps)),
          )
          .selected,
      isTrue,
    );

    await _openDrawer(tester);
    final reopenedSearch = tester.widget<TextField>(
      find.byKey(AppDrawer.searchKey),
    );
    expect(reopenedSearch.controller?.text, isEmpty);
    expect(find.text('Calendar'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await _disposeApp(tester);
  });

  testWidgets(
    'first tap highlights with inverse colours and Select launches it',
    (tester) async {
      final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
      final battery = FakeBatterySource();
      final catalog = FakeAppCatalog(apps: const [_calendar, _maps]);
      final homePress = FakeHomePressSource();
      await _pumpApp(
        tester,
        clock: clock,
        battery: battery,
        catalog: catalog,
        homePress: homePress,
      );

      final semantics = tester.ensureSemantics();

      await _openDrawer(tester);

      expect(_rowWidget(tester, _calendar).selected, isFalse);
      expect(_rowBackground(tester, _calendar), LcdPalette.glass);
      expect(_labelColor(tester, 'Calendar'), LcdPalette.ink);
      expect(
        tester.getSemantics(_appRow(_calendar)),
        isSemantics(
          label: 'Calendar',
          isButton: true,
          hasSelectedState: true,
          isSelected: false,
          hasTapAction: true,
        ),
      );

      await tester.tap(find.text('Select'));
      await _flushAsync(tester);
      expect(catalog.launchedApps, isEmpty);
      expect(find.byType(AppDrawer), findsOneWidget);

      await tester.tap(find.text('Calendar'));
      await tester.pump();

      expect(catalog.launchedApps, isEmpty);
      expect(find.byType(AppDrawer), findsOneWidget);
      expect(_rowWidget(tester, _calendar).selected, isTrue);
      expect(_rowBackground(tester, _calendar), LcdPalette.ink);
      expect(_labelColor(tester, 'Calendar'), LcdPalette.glass);
      expect(_rowWidget(tester, _maps).selected, isFalse);
      expect(_rowBackground(tester, _maps), LcdPalette.glass);
      expect(_labelColor(tester, 'Maps'), LcdPalette.ink);
      expect(
        tester.getSemantics(_appRow(_calendar)),
        isSemantics(
          label: 'Calendar',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );

      await tester.tap(find.text('Select'));
      await _flushAsync(tester);

      expect(catalog.launchedApps, [_calendar]);
      expect(find.byType(AppDrawer), findsNothing);
      expect(find.text('14:05'), findsWidgets);
      expect(find.text('Menu'), findsOneWidget);
      expect(catalog.activeChangeListeners, 0);
      expect(tester.takeException(), isNull);

      semantics.dispose();
      await _disposeApp(tester);
    },
  );

  testWidgets(
    'tapping another row moves the highlight; tapping the highlighted row launches',
    (tester) async {
      final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
      final battery = FakeBatterySource();
      final catalog = FakeAppCatalog(apps: const [_calendar, _maps]);
      final homePress = FakeHomePressSource();
      await _pumpApp(
        tester,
        clock: clock,
        battery: battery,
        catalog: catalog,
        homePress: homePress,
      );

      await _openDrawer(tester);

      await tester.tap(find.text('Maps'));
      await tester.pump();
      expect(catalog.launchedApps, isEmpty);
      expect(_rowWidget(tester, _maps).selected, isTrue);
      expect(_rowWidget(tester, _calendar).selected, isFalse);

      await tester.tap(find.text('Calendar'));
      await tester.pump();
      expect(catalog.launchedApps, isEmpty);
      expect(_rowWidget(tester, _calendar).selected, isTrue);
      expect(_rowWidget(tester, _maps).selected, isFalse);

      await tester.tap(find.text('Calendar'));
      await _flushAsync(tester);

      expect(catalog.launchedApps, [_calendar]);
      expect(find.byType(AppDrawer), findsNothing);
      expect(find.text('14:05'), findsWidgets);

      await _disposeApp(tester);
    },
  );

  testWidgets('failed launches keep the drawer open and reload the list', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    final catalog = FakeAppCatalog(
      apps: const [_calendar, _maps],
      launchResult: false,
    );
    final homePress = FakeHomePressSource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      catalog: catalog,
      homePress: homePress,
    );

    await _openDrawer(tester);
    expect(catalog.loadCount, 1);

    catalog.setApps(const [_camera, _maps]);
    await tester.tap(find.text('Calendar'));
    await tester.pump();
    expect(catalog.launchedApps, isEmpty);
    await tester.tap(find.text('Calendar'));
    await _flushAsync(tester);

    expect(tester.takeException(), isNull);
    expect(catalog.launchedApps, [_calendar]);
    expect(catalog.loadCount, 2);
    expect(find.byType(AppDrawer), findsOneWidget);
    expect(find.text('Calendar'), findsNothing);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Menu'), findsNothing);

    catalog.launchError = StateError('launch failed');
    catalog.setApps(const [_settings]);
    await tester.tap(find.text('Maps'));
    await tester.pump();
    await tester.tap(find.text('Maps'));
    await _flushAsync(tester);

    expect(tester.takeException(), isNull);
    expect(catalog.launchedApps, [_calendar, _maps]);
    expect(catalog.loadCount, 3);
    expect(find.byType(AppDrawer), findsOneWidget);
    expect(find.text('Maps'), findsNothing);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('14:05'), findsOneWidget);

    await _disposeApp(tester);
  });

  testWidgets('package changes refresh only while the drawer is open', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    final catalog = FakeAppCatalog(apps: const [_calendar]);
    final homePress = FakeHomePressSource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      catalog: catalog,
      homePress: homePress,
    );

    expect(catalog.activeChangeListeners, 0);
    expect(catalog.changeListenCount, 0);

    await _openDrawer(tester);
    expect(catalog.loadCount, 1);
    expect(catalog.activeChangeListeners, 1);
    expect(catalog.changeListenCount, 1);

    catalog.setApps(const [_calendar, _camera]);
    catalog.emitChange();
    await _flushAsync(tester);
    expect(catalog.loadCount, 2);
    expect(find.text('Camera'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await _flushAsync(tester);
    expect(catalog.activeChangeListeners, 0);
    expect(catalog.cancelCount, 1);
    expect(find.byType(MainMenu), findsOneWidget);
    expect(
      tester
          .widget<LcdSelectableRow>(
            find.byKey(MainMenu.itemKey(MainMenuItem.apps)),
          )
          .selected,
      isTrue,
    );

    catalog.setApps(const [_settings]);
    catalog.emitChange();
    await _flushAsync(tester);
    expect(catalog.loadCount, 2);

    await _openDrawer(tester);
    expect(catalog.loadCount, 3);
    expect(catalog.activeChangeListeners, 1);
    expect(catalog.changeListenCount, 2);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Calendar'), findsNothing);

    await _disposeApp(tester);
    expect(catalog.activeChangeListeners, 0);
  });

  testWidgets('rapid package changes coalesce into one queued refresh', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    final catalog = FakeAppCatalog(apps: const [_calendar])..holdLoads = true;
    final homePress = FakeHomePressSource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      catalog: catalog,
      homePress: homePress,
    );

    await _openDrawer(tester);
    expect(find.byKey(AppDrawer.loadingKey), findsOneWidget);
    expect(catalog.loadCount, 1);
    expect(catalog.pendingLoadCount, 1);

    catalog.setApps(const [_calendar, _camera]);
    catalog.emitChange();
    catalog.emitChange();
    catalog.emitChange();
    await tester.pump();

    expect(catalog.loadCount, 1);
    expect(catalog.pendingLoadCount, 1);
    expect(find.byKey(AppDrawer.loadingKey), findsOneWidget);

    catalog.completeNextLoad();
    await _flushAsync(tester);
    expect(catalog.loadCount, 2);
    expect(catalog.pendingLoadCount, 1);
    expect(find.text('Calendar'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);

    catalog.setApps(const [_camera, _settings]);
    catalog.completeNextLoad();
    await _flushAsync(tester);
    expect(catalog.loadCount, 2);
    expect(catalog.pendingLoadCount, 0);
    expect(find.text('Calendar'), findsNothing);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await _disposeApp(tester);
  });

  testWidgets('load failure shows a message and a package change retries', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    final catalog = FakeAppCatalog(apps: const [_calendar])..holdLoads = true;
    final homePress = FakeHomePressSource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      catalog: catalog,
      homePress: homePress,
    );

    await _openDrawer(tester);
    expect(find.byKey(AppDrawer.loadingKey), findsOneWidget);
    expect(find.text('LOADING'), findsOneWidget);

    catalog.failLoads = true;
    catalog.failNextLoad();
    await _flushAsync(tester);
    expect(tester.takeException(), isNull);
    expect(find.byKey(AppDrawer.errorKey), findsOneWidget);
    expect(find.text('APPS UNAVAILABLE'), findsOneWidget);
    expect(find.byKey(AppDrawer.listKey), findsNothing);

    catalog.failLoads = false;
    catalog.holdLoads = false;
    catalog.setApps(const [_calendar, _settings]);
    catalog.emitChange();
    await _flushAsync(tester);

    expect(catalog.loadCount, 2);
    expect(find.byKey(AppDrawer.errorKey), findsNothing);
    expect(find.text('Calendar'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    catalog.failLoads = true;
    catalog.emitChange();
    await _flushAsync(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(AppDrawer), findsOneWidget);
    expect(find.text('Calendar'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await _disposeApp(tester);
  });

  testWidgets(
    'search clears a hidden highlight and refresh keeps an existing one',
    (tester) async {
      final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
      final battery = FakeBatterySource();
      final catalog = FakeAppCatalog(apps: const [_calendar, _maps]);
      final homePress = FakeHomePressSource();
      await _pumpApp(
        tester,
        clock: clock,
        battery: battery,
        catalog: catalog,
        homePress: homePress,
      );

      await _openDrawer(tester);
      await tester.tap(find.text('Maps'));
      await tester.pump();
      expect(_rowWidget(tester, _maps).selected, isTrue);

      catalog.setApps(const [_calendar, _maps, _camera]);
      catalog.emitChange();
      await _flushAsync(tester);

      expect(catalog.loadCount, 2);
      expect(_rowWidget(tester, _maps).selected, isTrue);
      expect(find.text('Camera'), findsOneWidget);

      await tester.enterText(find.byKey(AppDrawer.searchKey), 'cam');
      await tester.pump();
      expect(find.text('Maps'), findsNothing);
      expect(find.text('Camera'), findsOneWidget);

      await tester.tap(find.text('Select'));
      await _flushAsync(tester);
      expect(catalog.launchedApps, isEmpty);
      expect(find.byType(AppDrawer), findsOneWidget);

      await tester.tap(find.text('Camera'));
      await tester.pump();
      expect(_rowWidget(tester, _camera).selected, isTrue);
      catalog.setApps(const [_calendar, _maps, _camera]);
      catalog.emitChange();
      await _flushAsync(tester);
      expect(_rowWidget(tester, _camera).selected, isTrue);

      await tester.enterText(find.byKey(AppDrawer.searchKey), '');
      await tester.pump();
      await tester.tap(find.text('Calendar'));
      await tester.pump();
      expect(_rowWidget(tester, _calendar).selected, isTrue);
      catalog.setApps(const [_maps, _camera]);
      catalog.emitChange();
      await _flushAsync(tester);
      expect(find.text('Calendar'), findsNothing);
      await tester.tap(find.text('Select'));
      await _flushAsync(tester);
      expect(catalog.launchedApps, isEmpty);
      expect(find.byType(AppDrawer), findsOneWidget);

      await _disposeApp(tester);
    },
  );

  testWidgets(
    'keyboard insets keep the list and softkeys above the keyboard without overlap',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
      final battery = FakeBatterySource();
      final catalog = FakeAppCatalog(
        apps: const [_calendar, _camera, _maps, _settings],
      );
      final homePress = FakeHomePressSource();
      await _pumpApp(
        tester,
        clock: clock,
        battery: battery,
        catalog: catalog,
        homePress: homePress,
      );

      await _openDrawer(tester);
      await tester.tap(find.byKey(AppDrawer.searchKey));
      await tester.pump();

      const keyboardHeight = 300.0;
      tester.view.viewInsets = const FakeViewPadding(bottom: keyboardHeight);
      await tester.pump();

      final listRect = tester.getRect(find.byKey(AppDrawer.listKey));
      final softKeyRect = tester.getRect(find.byType(SoftKeyBar));
      final searchRect = tester.getRect(find.byKey(AppDrawer.searchKey));
      final keyboardTop = 800 - keyboardHeight;

      expect(tester.takeException(), isNull);
      expect(listRect.height, greaterThan(0));
      expect(searchRect.bottom, lessThanOrEqualTo(listRect.top));
      expect(listRect.bottom, lessThanOrEqualTo(softKeyRect.top));
      expect(softKeyRect.height, greaterThanOrEqualTo(48));
      expect(softKeyRect.bottom, lessThanOrEqualTo(keyboardTop));
      expect(find.text('Select'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);

      await tester.tap(find.text('Back'));
      await _flushAsync(tester);
      expect(find.byType(AppDrawer), findsNothing);
      expect(find.byType(MainMenu), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _disposeApp(tester);
    },
  );

  testWidgets('long app names are ellipsized without overflowing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(260, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    const longLabel =
        'Supercalifragilisticexpialidocious Application With A Very Long Name 1234567890';
    const longApp = AppEntry(
      label: longLabel,
      packageName: 'com.example.long',
      activityName: 'com.example.long.Main',
    );
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    final catalog = FakeAppCatalog(apps: const [longApp, _maps]);
    final homePress = FakeHomePressSource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      catalog: catalog,
      homePress: homePress,
    );

    await _openDrawer(tester);

    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.text(longLabel));
    expect(text.maxLines, 1);
    expect(text.softWrap, isFalse);
    expect(text.overflow, TextOverflow.ellipsis);

    final paragraph = tester.renderObject<RenderParagraph>(
      find.text(longLabel),
    );
    expect(paragraph.didExceedMaxLines, isTrue);
    expect(tester.getRect(_appRow(longApp)).right, lessThanOrEqualTo(260));

    await tester.tap(find.text(longLabel));
    await tester.pump();

    expect(_rowWidget(tester, longApp).selected, isTrue);
    expect(_labelColor(tester, longLabel), LcdPalette.glass);
    expect(tester.takeException(), isNull);
    expect(
      tester
          .renderObject<RenderParagraph>(find.text(longLabel))
          .didExceedMaxLines,
      isTrue,
    );

    await _disposeApp(tester);
  });

  testWidgets('system Back goes up one level and does nothing on the clock', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    final catalog = FakeAppCatalog(apps: const [_calendar, _settings]);
    final homePress = FakeHomePressSource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      catalog: catalog,
      homePress: homePress,
    );

    await _openDrawer(tester);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await _flushAsync(tester);

    expect(find.byType(AppDrawer), findsNothing);
    expect(find.byType(MainMenu), findsOneWidget);
    expect(find.text('14:05'), findsOneWidget);
    expect(
      tester
          .widget<LcdSelectableRow>(
            find.byKey(MainMenu.itemKey(MainMenuItem.apps)),
          )
          .selected,
      isTrue,
    );
    expect(catalog.activeChangeListeners, 0);
    expect(catalog.cancelCount, 1);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await _flushAsync(tester);

    expect(find.byType(MainMenu), findsNothing);
    expect(find.text('14:05'), findsWidgets);
    expect(find.text('Menu'), findsOneWidget);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await _flushAsync(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('14:05'), findsWidgets);
    expect(find.byType(AppDrawer), findsNothing);
    expect(find.byType(MainMenu), findsNothing);

    await _disposeApp(tester);
  });

  testWidgets('inactive keeps the drawer; Home, hidden and paused close it', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    final catalog = FakeAppCatalog(apps: const [_calendar]);
    final homePress = FakeHomePressSource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      catalog: catalog,
      homePress: homePress,
    );

    homePress.pressHome();
    await tester.pump();
    expect(find.byType(AppDrawer), findsNothing);
    expect(find.text('14:05'), findsWidgets);

    await _openDrawer(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.byType(AppDrawer), findsOneWidget);
    expect(battery.activeListeners, 1);

    homePress.pressHome();
    await tester.pump();
    expect(find.byType(AppDrawer), findsNothing);
    expect(find.text('14:05'), findsWidgets);
    expect(catalog.activeChangeListeners, 0);

    await _openDrawer(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(battery.activeListeners, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(battery.activeListeners, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.byType(AppDrawer), findsNothing);
    expect(find.text('14:05'), findsWidgets);
    expect(catalog.activeChangeListeners, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(battery.activeListeners, 1);

    await _openDrawer(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.detached);
    await tester.pump();
    expect(battery.activeListeners, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byType(AppDrawer), findsNothing);
    expect(find.text('14:05'), findsWidgets);
    expect(catalog.activeChangeListeners, 0);

    await _disposeApp(tester);
  });

  testWidgets('clock time is current after going back to the clock', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
    final battery = FakeBatterySource();
    final catalog = FakeAppCatalog(apps: const [_calendar, _settings]);
    final homePress = FakeHomePressSource();
    await _pumpApp(
      tester,
      clock: clock,
      battery: battery,
      catalog: catalog,
      homePress: homePress,
    );

    await _openDrawer(tester);
    clock.advance(const Duration(seconds: 50));
    await tester.pump(const Duration(seconds: 50));
    expect(find.byType(AppDrawer), findsOneWidget);
    expect(find.text('14:06'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await _flushAsync(tester);
    expect(find.byType(AppDrawer), findsNothing);
    expect(find.byType(MainMenu), findsOneWidget);
    expect(find.text('14:06'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await _flushAsync(tester);

    expect(find.byType(MainMenu), findsNothing);
    expect(find.text('14:06'), findsWidgets);

    await _disposeApp(tester);
  });

  testWidgets(
    'LCD system bar style keeps navigation icons dark in every view',
    (tester) async {
      final clock = FakeClock(DateTime(2026, 12, 29, 14, 5, 10));
      final battery = FakeBatterySource();
      final catalog = FakeAppCatalog(apps: const [_calendar]);
      final homePress = FakeHomePressSource();
      await _pumpApp(
        tester,
        clock: clock,
        battery: battery,
        catalog: catalog,
        homePress: homePress,
      );

      SystemUiOverlayStyle currentStyle() {
        final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.descendant(
            of: find.byType(HomeScreen),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          ),
        );
        return region.value;
      }

      void expectDarkIcons(SystemUiOverlayStyle style) {
        expect(style, LcdSystemUi.overlayStyle);
        expect(style.statusBarIconBrightness, Brightness.dark);
        expect(style.systemNavigationBarIconBrightness, Brightness.dark);
        expect(style.systemNavigationBarColor, LcdPalette.glass);
        expect(style.systemNavigationBarDividerColor, LcdPalette.glass);
        expect(style.systemNavigationBarContrastEnforced, isFalse);
      }

      expectDarkIcons(currentStyle());
      await tester.tap(find.text('Menu'));
      await _flushAsync(tester);
      expect(find.byType(MainMenu), findsOneWidget);
      expectDarkIcons(currentStyle());

      await _openDrawer(tester);
      expectDarkIcons(currentStyle());

      await tester.tap(find.text('Back'));
      await _flushAsync(tester);
      expect(find.byType(MainMenu), findsOneWidget);
      await tester.tap(find.text('About'));
      await tester.pump();
      await tester.tap(find.text('About'));
      await _flushAsync(tester);
      expect(find.byType(AboutScreen), findsOneWidget);
      expectDarkIcons(currentStyle());

      await _disposeApp(tester);
    },
  );
}
