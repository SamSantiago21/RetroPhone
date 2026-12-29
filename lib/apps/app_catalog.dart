import 'package:flutter/services.dart';

import 'app_entry.dart';

abstract interface class AppCatalog {
  Future<List<AppEntry>> loadApps();

  Future<bool> launchApp(AppEntry app);

  Future<bool> openSettings();

  Stream<void> get changes;
}

final class PlatformAppCatalog implements AppCatalog {
  const PlatformAppCatalog();

  static const MethodChannel _methods = MethodChannel('retro_phone/apps');
  static const EventChannel _changes = EventChannel('retro_phone/apps/changes');

  @override
  Future<List<AppEntry>> loadApps() async {
    final result = await _methods.invokeMethod<Object?>('listApps');
    if (result is! List) {
      throw const FormatException('App list must be a list.');
    }
    return result.map(AppEntry.fromPlatform).toList(growable: false);
  }

  @override
  Future<bool> launchApp(AppEntry app) async {
    final launched = await _methods.invokeMethod<bool>(
      'launchApp',
      <String, Object?>{
        'package': app.packageName,
        'activity': app.activityName,
      },
    );
    return launched ?? false;
  }

  @override
  Future<bool> openSettings() async {
    final opened = await _methods.invokeMethod<bool>('openSettings');
    return opened ?? false;
  }

  @override
  Stream<void> get changes {
    return _changes.receiveBroadcastStream().map<void>((_) {});
  }
}
