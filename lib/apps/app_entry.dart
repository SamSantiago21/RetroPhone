final class AppEntry {
  const AppEntry({
    required this.label,
    required this.packageName,
    this.activityName,
  });

  final String label;
  final String packageName;

  /// The explicit launcher activity, or null for the Settings fallback, which
  /// is launched with the Android ACTION_SETTINGS intent.
  final String? activityName;

  bool get isSettingsFallback => activityName == null;

  String get id => '$packageName/${activityName ?? ''}';

  static AppEntry fromPlatform(Object? value) {
    if (value is! Map) {
      throw const FormatException('App entry must be a map.');
    }

    final label = value['label'];
    final package = value['package'];
    final activity = value['activity'];

    if (label is! String || label.trim().isEmpty) {
      throw const FormatException('App entry is missing a label.');
    }
    if (package is! String || package.trim().isEmpty) {
      throw const FormatException('App entry is missing a package.');
    }
    if (activity != null && activity is! String) {
      throw const FormatException('App entry activity must be a string.');
    }

    final trimmedActivity = (activity as String?)?.trim();
    return AppEntry(
      label: label.trim(),
      packageName: package.trim(),
      activityName: trimmedActivity == null || trimmedActivity.isEmpty
          ? null
          : trimmedActivity,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AppEntry &&
        other.label == label &&
        other.packageName == packageName &&
        other.activityName == activityName;
  }

  @override
  int get hashCode => Object.hash(label, packageName, activityName);

  @override
  String toString() {
    return 'AppEntry(label: $label, package: $packageName, '
        'activity: $activityName)';
  }
}

List<AppEntry> sortAppEntries(Iterable<AppEntry> apps) {
  final sorted = apps.toList();
  sorted.sort((a, b) {
    var result = a.label.toLowerCase().compareTo(b.label.toLowerCase());
    if (result != 0) {
      return result;
    }
    result = a.label.compareTo(b.label);
    if (result != 0) {
      return result;
    }
    result = a.packageName.toLowerCase().compareTo(b.packageName.toLowerCase());
    if (result != 0) {
      return result;
    }
    result = a.packageName.compareTo(b.packageName);
    if (result != 0) {
      return result;
    }
    return (a.activityName ?? '').compareTo(b.activityName ?? '');
  });
  return List.unmodifiable(sorted);
}

List<AppEntry> filterAppEntries(Iterable<AppEntry> apps, String query) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) {
    return List.unmodifiable(apps);
  }
  return List.unmodifiable(
    apps.where((app) => app.label.toLowerCase().contains(normalized)),
  );
}
