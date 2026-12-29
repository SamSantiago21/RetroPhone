import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:retro_phone/apps/home_press_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('platform Home press source forwards only homePressed calls', () async {
    const codec = StandardMethodCodec();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const source = PlatformHomePressSource();

    final homePresses = <void>[];
    final subscription = source.presses.listen(homePresses.add);
    addTearDown(subscription.cancel);

    final message = Completer<void>();
    final otherMessage = Completer<void>();

    await messenger.handlePlatformMessage(
      'retro_phone/launcher',
      codec.encodeMethodCall(const MethodCall('other')),
      (_) => otherMessage.complete(),
    );
    await otherMessage.future;
    expect(homePresses, isEmpty);

    await messenger.handlePlatformMessage(
      'retro_phone/launcher',
      codec.encodeMethodCall(const MethodCall('homePressed')),
      (_) => message.complete(),
    );
    await message.future;

    expect(homePresses, hasLength(1));
  });
}
