import 'dart:async';

import 'package:flutter/services.dart';

abstract interface class HomePressSource {
  Stream<void> get presses;
}

final class PlatformHomePressSource implements HomePressSource {
  const PlatformHomePressSource();

  static const MethodChannel _channel = MethodChannel('retro_phone/launcher');
  static final StreamController<void> _presses =
      StreamController<void>.broadcast();
  static bool _handlerInstalled = false;

  @override
  Stream<void> get presses {
    if (!_handlerInstalled) {
      _handlerInstalled = true;
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'homePressed') {
          _presses.add(null);
        }
        return null;
      });
    }
    return _presses.stream;
  }
}
