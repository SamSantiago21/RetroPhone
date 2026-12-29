import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:retro_phone/app.dart';
import 'package:retro_phone/notifications/notification_source.dart';
import 'package:retro_phone/notifications/notifications_screen.dart';
import 'package:retro_phone/settings/retro_settings.dart';
import 'package:retro_phone/settings/settings_screen.dart';
import 'package:retro_phone/theme/lcd_theme.dart';
import 'package:retro_phone/widgets/lcd_screen.dart';

import 'support/fakes.dart';

class _FakeNotificationSource implements NotificationSource {
  _FakeNotificationSource({
    required this.enabled,
    List<NotificationEntry> items = const [],
  }) : _items = List.of(items);

  bool enabled;
  final List<NotificationEntry> _items;
  int openSettingsCount = 0;
  final List<String> openedKeys = [];
  final List<String> dismissedKeys = [];
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Future<bool> isEnabled() async => enabled;

  @override
  Future<bool> openSettings() async {
    openSettingsCount++;
    return true;
  }

  @override
  Future<List<NotificationEntry>> getNotifications() async => List.of(_items);

  @override
  Future<bool> openNotification(String key) async {
    openedKeys.add(key);
    return true;
  }

  @override
  Future<bool> dismissNotification(String key) async {
    dismissedKeys.add(key);
    _items.removeWhere((item) => item.key == key && item.clearable);
    return true;
  }

  @override
  Stream<void> get changes => _changes.stream;

  Future<void> close() => _changes.close();
}

const _clearable = NotificationEntry(
  key: 'k1',
  packageName: 'com.example.msg',
  appLabel: 'Messages',
  title: 'Alex',
  text: 'See you at 5',
  postTime: 200,
  clearable: true,
);

const _ongoing = NotificationEntry(
  key: 'k2',
  packageName: 'com.example.timer',
  appLabel: 'Timer',
  title: 'Running',
  text: '04:10 left',
  postTime: 100,
  clearable: false,
);

void main() {
  test('NotificationEntry.fromPlatform parses and validates', () {
    final entry = NotificationEntry.fromPlatform({
      'key': 'k1',
      'packageName': 'com.example.msg',
      'appLabel': 'Messages',
      'title': 'Hi',
      'text': 'Hello',
      'postTime': 123,
      'clearable': true,
    });
    expect(entry.key, 'k1');
    expect(entry.clearable, isTrue);
    expect(() => NotificationEntry.fromPlatform({}), throwsFormatException);
  });

  test('PlatformNotificationSource invokes expected channel methods', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('retro_phone/notifications');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'isEnabled':
        case 'openSettings':
        case 'openNotification':
        case 'dismissNotification':
          return true;
        case 'getNotifications':
          return [
            {
              'key': 'k1',
              'packageName': 'com.example.msg',
              'appLabel': 'Messages',
              'title': 'Hi',
              'text': 'Hello',
              'postTime': 10,
              'clearable': true,
            },
          ];
        default:
          return null;
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    const source = PlatformNotificationSource();
    expect(await source.isEnabled(), isTrue);
    expect(await source.openSettings(), isTrue);
    expect(await source.getNotifications(), hasLength(1));
    expect(await source.openNotification('k1'), isTrue);
    expect(await source.dismissNotification('k1'), isTrue);
    expect(calls.map((c) => c.method), [
      'isEnabled',
      'openSettings',
      'getNotifications',
      'openNotification',
      'dismissNotification',
    ]);
  });

  testWidgets('disabled state explains access before opening settings', (
    tester,
  ) async {
    final source = _FakeNotificationSource(enabled: false);
    addTearDown(source.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildLcdTheme(),
        home: Scaffold(body: NotificationsScreen(source: source)),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byKey(NotificationsScreen.explainerKey), findsOneWidget);
    expect(find.textContaining('NEVER STORES OR LOGS'), findsOneWidget);
    expect(source.openSettingsCount, 0);

    final row = find.byKey(NotificationsScreen.enableRowKey);
    await tester.tap(row);
    await tester.pump();
    expect(source.openSettingsCount, 0);
    await tester.tap(row);
    await tester.pump();
    expect(source.openSettingsCount, 1);
  });

  testWidgets('tap opens notification; dismiss only for clearable items', (
    tester,
  ) async {
    final source = _FakeNotificationSource(
      enabled: true,
      items: const [_clearable, _ongoing],
    );
    addTearDown(source.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildLcdTheme(),
        home: Scaffold(body: NotificationsScreen(source: source)),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byKey(NotificationsScreen.itemKey('k1')), findsOneWidget);
    expect(find.byKey(NotificationsScreen.dismissKey('k1')), findsOneWidget);
    expect(find.byKey(NotificationsScreen.itemKey('k2')), findsOneWidget);
    expect(find.byKey(NotificationsScreen.dismissKey('k2')), findsNothing);

    await tester.tap(find.byKey(NotificationsScreen.itemKey('k2')));
    await tester.pump();
    expect(source.openedKeys, ['k2']);
    expect(source.dismissedKeys, isEmpty);

    await tester.tap(find.byKey(NotificationsScreen.dismissKey('k1')));
    await tester.pump();
    await tester.pump();
    expect(source.dismissedKeys, ['k1']);
    expect(find.byKey(NotificationsScreen.itemKey('k1')), findsNothing);
    expect(find.byKey(NotificationsScreen.itemKey('k2')), findsOneWidget);
  });

  testWidgets('opens from Home status strip and Settings; Back returns right', (
    tester,
  ) async {
    final source = _FakeNotificationSource(enabled: true);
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
        notificationSource: source,
      ),
    );
    await tester.pump();
    await tester.pump();

    // Open from Home status strip.
    await tester.tap(find.byKey(LcdScreen.statusKey));
    await tester.pump();
    await tester.pump();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(find.text('NO NOTIFICATIONS'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pump();
    expect(find.byType(NotificationsScreen), findsNothing);
    expect(find.text('Menu'), findsOneWidget);

    // Open from Settings.
    await tester.tap(find.text('Menu'));
    await tester.pump();
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.tap(find.text('Settings'));
    await tester.pump();

    final row = find.byKey(SettingsScreen.rowKey(SettingsRow.notifications));
    await tester.scrollUntilVisible(row, 100);
    await tester.tap(row);
    await tester.pump();
    await tester.tap(row);
    await tester.pump();
    await tester.pump();
    expect(find.byType(NotificationsScreen), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pump();
    expect(find.byType(NotificationsScreen), findsNothing);
    expect(find.byType(SettingsScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
