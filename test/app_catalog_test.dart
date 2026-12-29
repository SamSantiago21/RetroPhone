import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:retro_phone/apps/app_catalog.dart';
import 'package:retro_phone/apps/app_entry.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const appsChannel = MethodChannel('retro_phone/apps');
  const changesChannel = EventChannel('retro_phone/apps/changes');

  tearDown(() {
    messenger.setMockMethodCallHandler(appsChannel, null);
    messenger.setMockStreamHandler(changesChannel, null);
  });

  test('loadApps parses maps and launchApp sends the component', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(appsChannel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'listApps':
          return <Object?>[
            <String, Object?>{
              'label': 'Settings',
              'package': 'com.android.settings',
              'activity': null,
            },
            <String, Object?>{
              'label': 'Calendar',
              'package': 'com.calendar',
              'activity': 'com.calendar.Main',
            },
          ];
        case 'launchApp':
          return call.arguments['activity'] == null;
        default:
          return null;
      }
    });

    const catalog = PlatformAppCatalog();
    final apps = await catalog.loadApps();

    expect(calls.single.method, 'listApps');
    expect(apps, const [
      AppEntry(label: 'Settings', packageName: 'com.android.settings'),
      AppEntry(
        label: 'Calendar',
        packageName: 'com.calendar',
        activityName: 'com.calendar.Main',
      ),
    ]);

    expect(await catalog.launchApp(apps.first), isTrue);
    expect(calls.last.method, 'launchApp');
    expect(calls.last.arguments, <String, Object?>{
      'package': 'com.android.settings',
      'activity': null,
    });

    expect(await catalog.launchApp(apps.last), isFalse);
    expect(calls.last.arguments, <String, Object?>{
      'package': 'com.calendar',
      'activity': 'com.calendar.Main',
    });
  });

  test('loadApps rejects a malformed payload', () async {
    messenger.setMockMethodCallHandler(appsChannel, (call) async {
      return <Object?>[
        <String, Object?>{'label': 'Broken'},
      ];
    });

    await expectLater(
      const PlatformAppCatalog().loadApps(),
      throwsFormatException,
    );
  });

  test('openSettings invokes openSettings and maps the result', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(appsChannel, (call) async {
      calls.add(call);
      return calls.length == 1 ? true : null;
    });

    const catalog = PlatformAppCatalog();
    expect(await catalog.openSettings(), isTrue);
    expect(calls.single.method, 'openSettings');
    expect(calls.single.arguments, isNull);

    expect(await catalog.openSettings(), isFalse);
  });

  test('changes listens, forwards events and cancels', () async {
    final listened = Completer<void>();
    final cancelled = Completer<void>();
    final received = Completer<void>();
    MockStreamHandlerEventSink? events;

    messenger.setMockStreamHandler(
      changesChannel,
      MockStreamHandler.inline(
        onListen: (arguments, sink) {
          events = sink;
          listened.complete();
        },
        onCancel: (arguments) {
          cancelled.complete();
        },
      ),
    );

    final subscription = const PlatformAppCatalog().changes.listen((_) {
      if (!received.isCompleted) {
        received.complete();
      }
    });

    await listened.future;
    events!.success(true);
    await received.future;

    await subscription.cancel();
    await cancelled.future;
  });
}
