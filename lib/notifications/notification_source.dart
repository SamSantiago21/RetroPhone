import 'package:flutter/services.dart';

/// In-memory view of one active Android notification. Never persisted or logged.
final class NotificationEntry {
  const NotificationEntry({
    required this.key,
    required this.packageName,
    required this.appLabel,
    required this.title,
    required this.text,
    required this.postTime,
    required this.clearable,
  });

  final String key;
  final String packageName;
  final String appLabel;
  final String title;
  final String text;
  final int postTime;
  final bool clearable;

  static NotificationEntry fromPlatform(Object? value) {
    if (value is! Map) {
      throw const FormatException('Notification entry must be a map.');
    }
    final key = value['key'];
    final packageName = value['packageName'];
    final appLabel = value['appLabel'];
    if (key is! String || key.isEmpty) {
      throw const FormatException('Notification entry is missing a key.');
    }
    if (packageName is! String || packageName.isEmpty) {
      throw const FormatException('Notification entry is missing a package.');
    }
    return NotificationEntry(
      key: key,
      packageName: packageName,
      appLabel: appLabel is String && appLabel.isNotEmpty
          ? appLabel
          : packageName,
      title: value['title'] is String ? value['title'] as String : '',
      text: value['text'] is String ? value['text'] as String : '',
      postTime: (value['postTime'] as num?)?.toInt() ?? 0,
      clearable: value['clearable'] == true,
    );
  }
}

abstract interface class NotificationSource {
  Future<bool> isEnabled();

  Future<bool> openSettings();

  Future<List<NotificationEntry>> getNotifications();

  Future<bool> openNotification(String key);

  Future<bool> dismissNotification(String key);

  Stream<void> get changes;
}

final class PlatformNotificationSource implements NotificationSource {
  const PlatformNotificationSource();

  static const MethodChannel _methods = MethodChannel(
    'retro_phone/notifications',
  );
  static const EventChannel _changes = EventChannel(
    'retro_phone/notifications/changes',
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
  Future<List<NotificationEntry>> getNotifications() async {
    final result = await _methods.invokeMethod<Object?>('getNotifications');
    if (result is! List) {
      throw const FormatException('Notifications payload must be a list.');
    }
    return result.map(NotificationEntry.fromPlatform).toList(growable: false);
  }

  @override
  Future<bool> openNotification(String key) async {
    return (await _methods.invokeMethod<bool>('openNotification', {
          'key': key,
        })) ??
        false;
  }

  @override
  Future<bool> dismissNotification(String key) async {
    return (await _methods.invokeMethod<bool>('dismissNotification', {
          'key': key,
        })) ??
        false;
  }

  @override
  Stream<void> get changes =>
      _changes.receiveBroadcastStream().map<void>((_) {});
}
