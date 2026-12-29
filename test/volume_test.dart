import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:retro_phone/app.dart';
import 'package:retro_phone/settings/retro_settings.dart';
import 'package:retro_phone/settings/settings_screen.dart';
import 'package:retro_phone/theme/lcd_theme.dart';
import 'package:retro_phone/volume/volume_screen.dart';
import 'package:retro_phone/volume/volume_source.dart';

import 'support/fakes.dart';

class _FakeVolumeSource implements VolumeSource {
  _FakeVolumeSource({required this.state});

  VolumeState state;
  int openSettingsCount = 0;
  final List<String> adjusted = [];
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Future<bool> isEnabled() async => state.enabled;

  @override
  Future<bool> openSettings() async {
    openSettingsCount++;
    return true;
  }

  @override
  Future<VolumeState> getVolume() async => state;

  @override
  Future<VolumeState> adjustVolume(String direction) async {
    adjusted.add(direction);
    if (direction == 'up' && state.current < state.max) {
      state = VolumeState(
        enabled: state.enabled,
        current: state.current + 1,
        max: state.max,
        dndRestricted: state.dndRestricted,
      );
    } else if (direction == 'down' && state.current > 0) {
      state = VolumeState(
        enabled: state.enabled,
        current: state.current - 1,
        max: state.max,
        dndRestricted: state.dndRestricted,
      );
    } else if (direction == 'toggleMute') {
      state = VolumeState(
        enabled: state.enabled,
        current: state.muted ? 7 : 0,
        max: state.max,
        dndRestricted: state.dndRestricted,
      );
    }
    return state;
  }

  @override
  Stream<void> get changes => _changes.stream;

  void emitChange() => _changes.add(null);

  Future<void> close() => _changes.close();
}

Future<void> _tapRowTwice(WidgetTester tester, VolumeRow row) async {
  final finder = find.byKey(VolumeScreen.rowKey(row));
  await tester.tap(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
  await tester.pump();
}

void main() {
  test('VolumeState.fromPlatform clamps and validates', () {
    final state = VolumeState.fromPlatform({
      'enabled': true,
      'current': 99,
      'max': 15,
      'dndRestricted': true,
    });
    expect(state.enabled, isTrue);
    expect(state.current, 15);
    expect(state.max, 15);
    expect(state.dndRestricted, isTrue);
    expect(() => VolumeState.fromPlatform('bad'), throwsFormatException);
  });

  test('PlatformVolumeSource calls expected channel methods', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('retro_phone/volume');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'isEnabled':
          return true;
        case 'openSettings':
          return true;
        case 'getVolume':
        case 'adjustVolume':
          return {
            'enabled': true,
            'current': 5,
            'max': 15,
            'dndRestricted': false,
          };
        default:
          return null;
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    const source = PlatformVolumeSource();
    expect(await source.isEnabled(), isTrue);
    expect(await source.openSettings(), isTrue);
    expect((await source.getVolume()).current, 5);
    expect((await source.adjustVolume('up')).current, 5);
    expect(calls.map((c) => c.method), [
      'isEnabled',
      'openSettings',
      'getVolume',
      'adjustVolume',
    ]);
    expect(calls.last.arguments, {'direction': 'up'});
  });

  testWidgets('disabled state explains access before opening settings', (
    tester,
  ) async {
    final source = _FakeVolumeSource(
      state: const VolumeState(
        enabled: false,
        current: 5,
        max: 15,
        dndRestricted: false,
      ),
    );
    addTearDown(source.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildLcdTheme(),
        home: Scaffold(body: VolumeScreen(source: source)),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byKey(VolumeScreen.explainerKey), findsOneWidget);
    expect(find.textContaining('NO SCREEN CONTENT'), findsOneWidget);
    expect(find.textContaining('NO OVERLAY PERMISSION'), findsOneWidget);
    expect(source.openSettingsCount, 0);

    await _tapRowTwice(tester, VolumeRow.openSettings);
    expect(source.openSettingsCount, 1);
  });

  testWidgets('enabled state adjusts volume, mute, and shows DND notice', (
    tester,
  ) async {
    final source = _FakeVolumeSource(
      state: const VolumeState(
        enabled: true,
        current: 7,
        max: 15,
        dndRestricted: true,
      ),
    );
    addTearDown(source.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildLcdTheme(),
        home: Scaffold(body: VolumeScreen(source: source)),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('7/15'), findsOneWidget);
    expect(find.byKey(VolumeScreen.dndKey), findsOneWidget);

    await _tapRowTwice(tester, VolumeRow.up);
    expect(find.text('8/15'), findsOneWidget);

    await _tapRowTwice(tester, VolumeRow.down);
    expect(find.text('7/15'), findsOneWidget);

    await _tapRowTwice(tester, VolumeRow.toggleMute);
    expect(find.text('MUTE'), findsOneWidget);
    expect(source.adjusted, ['up', 'down', 'toggleMute']);
  });

  testWidgets('Volume panel opens from Settings and Back returns', (
    tester,
  ) async {
    final source = _FakeVolumeSource(
      state: const VolumeState(
        enabled: false,
        current: 5,
        max: 15,
        dndRestricted: false,
      ),
    );
    addTearDown(source.close);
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
        volumeSource: source,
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

    final row = find.byKey(SettingsScreen.rowKey(SettingsRow.volume));
    await tester.scrollUntilVisible(row, 100);
    await tester.tap(row);
    await tester.pump();
    await tester.tap(row);
    await tester.pump();
    await tester.pump();

    expect(find.byType(VolumeScreen), findsOneWidget);
    expect(find.text('VOLUME PANEL'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pump();
    expect(find.byType(VolumeScreen), findsNothing);
    expect(find.byType(SettingsScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
