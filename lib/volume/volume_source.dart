import 'package:flutter/services.dart';

/// Snapshot of the media volume and VolumeKeyService state.
final class VolumeState {
  const VolumeState({
    required this.enabled,
    required this.current,
    required this.max,
    required this.dndRestricted,
  });

  final bool enabled;
  final int current;
  final int max;
  final bool dndRestricted;

  bool get muted => current <= 0;

  static const VolumeState empty = VolumeState(
    enabled: false,
    current: 0,
    max: 15,
    dndRestricted: false,
  );

  static VolumeState fromPlatform(Object? value) {
    if (value is! Map) {
      throw const FormatException('Volume state must be a map.');
    }
    final enabled = value['enabled'] == true;
    final maxRaw = (value['max'] as num?)?.toInt() ?? 1;
    final max = maxRaw < 1 ? 1 : maxRaw;
    final currentRaw = (value['current'] as num?)?.toInt() ?? 0;
    final current = currentRaw.clamp(0, max);
    final dndRestricted = value['dndRestricted'] == true;
    return VolumeState(
      enabled: enabled,
      current: current,
      max: max,
      dndRestricted: dndRestricted,
    );
  }
}

abstract interface class VolumeSource {
  Future<bool> isEnabled();

  Future<bool> openSettings();

  Future<VolumeState> getVolume();

  Future<VolumeState> adjustVolume(String direction);

  Stream<void> get changes;
}

final class PlatformVolumeSource implements VolumeSource {
  const PlatformVolumeSource();

  static const MethodChannel _methods = MethodChannel('retro_phone/volume');
  static const EventChannel _changes = EventChannel(
    'retro_phone/volume/changes',
  );

  @override
  Future<bool> isEnabled() async {
    return (await _methods.invokeMethod<bool>('isEnabled')) ?? false;
  }

  @override
  Future<bool> openSettings() async {
    return (await _methods.invokeMethod<bool>('openSettings')) ?? false;
  }

  @override
  Future<VolumeState> getVolume() async {
    final result = await _methods.invokeMethod<Object?>('getVolume');
    return VolumeState.fromPlatform(result);
  }

  @override
  Future<VolumeState> adjustVolume(String direction) async {
    final result = await _methods.invokeMethod<Object?>('adjustVolume', {
      'direction': direction,
    });
    return VolumeState.fromPlatform(result);
  }

  @override
  Stream<void> get changes =>
      _changes.receiveBroadcastStream().map<void>((_) {});
}
