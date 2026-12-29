import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:retro_phone/app.dart';
import 'package:retro_phone/settings/retro_settings.dart';
import 'package:retro_phone/settings/settings_screen.dart';
import 'package:retro_phone/theme/lcd_theme.dart';
import 'package:retro_phone/wallpaper/pixel_pattern.dart';
import 'package:retro_phone/wallpaper/wallpaper_screen.dart';
import 'package:retro_phone/wallpaper/wallpaper_setter.dart';

import 'support/fakes.dart';

class _FakeSetter implements WallpaperSetter {
  PixelPattern? lastPattern;
  Color? lastGlass;
  Color? lastInk;
  bool result = true;

  @override
  Future<bool> setLockWallpaper(
    PixelPattern pattern, {
    required Color glass,
    required Color ink,
  }) async {
    lastPattern = pattern;
    lastGlass = glass;
    lastInk = ink;
    return result;
  }
}

void main() {
  test('generation is reproducible for a seed and mirrored', () {
    final first = generatePixelPattern(Random(99), seed: 1234);
    final second = generatePixelPattern(Random(5), seed: 1234);
    expect(first, second);
    expect(first.columns, greaterThan(0));
    expect(first.cells, hasLength(first.columns * first.rows));
    for (var row = 0; row < first.rows; row++) {
      for (var column = 0; column < first.columns; column++) {
        expect(
          first.inkAt(column, row),
          first.inkAt(first.columns - 1 - column, row),
        );
      }
    }
  });

  test('patterns are neither blank nor solid and differ by seed', () {
    final a = generatePixelPattern(Random(1), seed: 1);
    final b = generatePixelPattern(Random(2), seed: 2);
    expect(a.inkCount, greaterThan(a.cells.length * 0.05));
    expect(a.inkCount, lessThan(a.cells.length * 0.95));
    expect(a, isNot(b));
    expect(a.toRows(), hasLength(a.rows));
    expect(a.toRows().first, hasLength(a.columns));
  });

  testWidgets('preview, regenerate, then confirm before setting', (
    tester,
  ) async {
    final setter = _FakeSetter();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLcdTheme(),
        home: Scaffold(
          body: WallpaperScreen(random: Random(42), setter: setter),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(WallpaperScreen.previewKey), findsOneWidget);
    final seedText = tester
        .widget<Text>(find.byKey(WallpaperScreen.seedKey))
        .data!;
    expect(seedText, startsWith('SEED '));

    // Regenerate: double-tap pattern.
    await tester.tap(
      find.byKey(WallpaperScreen.rowKey(WallpaperRow.newPattern)),
    );
    await tester.pump();
    await tester.tap(
      find.byKey(WallpaperScreen.rowKey(WallpaperRow.newPattern)),
    );
    await tester.pump();
    final seedAfter = tester
        .widget<Text>(find.byKey(WallpaperScreen.seedKey))
        .data!;
    expect(seedAfter, isNot(seedText));
    expect(setter.lastPattern, isNull);

    // Set requires the confirm step.
    await tester.tap(find.byKey(WallpaperScreen.rowKey(WallpaperRow.setLock)));
    await tester.pump();
    await tester.tap(find.byKey(WallpaperScreen.rowKey(WallpaperRow.setLock)));
    await tester.pump();
    expect(setter.lastPattern, isNull);
    expect(
      find.byKey(WallpaperScreen.rowKey(WallpaperRow.confirm)),
      findsOneWidget,
    );

    await tester.tap(find.byKey(WallpaperScreen.rowKey(WallpaperRow.confirm)));
    await tester.pump();
    await tester.tap(find.byKey(WallpaperScreen.rowKey(WallpaperRow.confirm)));
    await tester.pump();
    await tester.pump();

    expect(setter.lastPattern, isNotNull);
    expect(setter.lastGlass, isNotNull);
    expect(find.text('LOCK SCREEN SET'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancel at confirmation does not set anything', (tester) async {
    final setter = _FakeSetter();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLcdTheme(),
        home: Scaffold(
          body: WallpaperScreen(random: Random(42), setter: setter),
        ),
      ),
    );
    await tester.pump();

    Future<void> tapRow(WallpaperRow row) async {
      await tester.tap(find.byKey(WallpaperScreen.rowKey(row)));
      await tester.pump();
      await tester.tap(find.byKey(WallpaperScreen.rowKey(row)));
      await tester.pump();
    }

    await tapRow(WallpaperRow.setLock);
    await tapRow(WallpaperRow.cancel);
    expect(setter.lastPattern, isNull);
    expect(
      find.byKey(WallpaperScreen.rowKey(WallpaperRow.setLock)),
      findsOneWidget,
    );
  });

  testWidgets('failed set shows COULD NOT SET', (tester) async {
    final setter = _FakeSetter()..result = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLcdTheme(),
        home: Scaffold(
          body: WallpaperScreen(random: Random(42), setter: setter),
        ),
      ),
    );
    await tester.pump();

    Future<void> tapRow(WallpaperRow row) async {
      await tester.tap(find.byKey(WallpaperScreen.rowKey(row)));
      await tester.pump();
      await tester.tap(find.byKey(WallpaperScreen.rowKey(row)));
      await tester.pump();
    }

    await tapRow(WallpaperRow.setLock);
    await tapRow(WallpaperRow.confirm);
    await tester.pump();

    expect(setter.lastPattern, isNotNull);
    expect(find.text('COULD NOT SET'), findsOneWidget);
  });

  test('PlatformWallpaperSetter sends pattern and ARGB colours', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('retro_phone/wallpaper');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    MethodCall? captured;
    messenger.setMockMethodCallHandler(channel, (call) async {
      captured = call;
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final pattern = generatePixelPattern(Random(1), seed: 7);
    const setter = PlatformWallpaperSetter();
    final ok = await setter.setLockWallpaper(
      pattern,
      glass: LcdPalette.glass,
      ink: LcdPalette.ink,
    );

    expect(ok, isTrue);
    expect(captured, isNotNull);
    expect(captured!.method, 'setLockWallpaper');
    final args = captured!.arguments as Map<Object?, Object?>;
    expect(args['columns'], pattern.columns);
    expect(args['rows'], pattern.rows);
    expect(args['cells'], pattern.toRows());
    expect(args['glass'], LcdPalette.glass.toARGB32());
    expect(args['ink'], LcdPalette.ink.toARGB32());
  });

  testWidgets('Wallpaper opens from Settings and Back returns to Settings', (
    tester,
  ) async {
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
        settings: RetroSettings(store: MemorySettingsStore()),
        pauseRandom: Random(42),
        wallpaperSetter: _FakeSetter(),
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Menu'));
    await tester.pump();
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.byType(SettingsScreen), findsOneWidget);

    final row = find.byKey(SettingsScreen.rowKey(SettingsRow.wallpaper));
    await tester.scrollUntilVisible(row, 100);
    await tester.tap(row);
    await tester.pump();
    await tester.tap(row);
    await tester.pump();
    expect(find.byType(WallpaperScreen), findsOneWidget);
    expect(find.text('LOCK WALLPAPER'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pump();
    expect(find.byType(WallpaperScreen), findsNothing);
    expect(find.byType(SettingsScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
