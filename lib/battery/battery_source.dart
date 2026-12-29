import 'package:flutter/services.dart';

abstract interface class BatterySource {
  Stream<int> get levels;
}

final class EventChannelBatterySource implements BatterySource {
  const EventChannelBatterySource();

  static const EventChannel _channel = EventChannel('retro_phone/battery');

  @override
  Stream<int> get levels => _channel.receiveBroadcastStream().map(_toPercent);

  static int _toPercent(Object? event) {
    if (event is! int) {
      throw const FormatException('Battery level must be an integer.');
    }
    if (event < 0) {
      return 0;
    }
    if (event > 100) {
      return 100;
    }
    return event;
  }
}
