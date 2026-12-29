import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../apps/app_entry.dart';
import '../theme/lcd_themes.dart';

/// Persistence backend for [RetroSettings]. The platform implementation
/// (milestone 5) stores one JSON blob in SharedPreferences via Kotlin;
/// tests and previews use the in-memory implementation.
abstract interface class SettingsStore {
  Future<String?> read();

  Future<void> write(String value);
}

final class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore([this._value]);

  String? _value;

  @override
  Future<String?> read() async => _value;

  @override
  Future<void> write(String value) async => _value = value;

  String? get stored => _value;
}

/// Platform store backed by Kotlin SharedPreferences (no permission needed).
final class PlatformSettingsStore implements SettingsStore {
  const PlatformSettingsStore();

  static const MethodChannel _channel = MethodChannel('retro_phone/settings');

  @override
  Future<String?> read() => _channel.invokeMethod<String>('getSettings');

  @override
  Future<void> write(String value) async {
    await _channel.invokeMethod<bool>('setSettings', <String, Object?>{
      'value': value,
    });
  }
}

/// All user settings, held in [ChangeNotifier] so the app can rebuild
/// its theme and home layout when a value changes.
final class RetroSettings extends ChangeNotifier {
  RetroSettings({this._store});

  final SettingsStore? _store;
  bool _loaded = false;

  LcdThemeId themeId = LcdThemeId.moss;
  LcdThemeMode themeMode = LcdThemeMode.auto;
  LcdTextSize textSize = LcdTextSize.standard;
  LcdLayout layout = LcdLayout.list;

  /// Ordered essential app ids shown on Home (no fixed cap; Home scrolls).
  List<String> essentialIds = const [];

  /// App ids hidden from the app list (still reachable via search).
  Set<String> hiddenIds = const {};

  /// User-chosen display labels by app id.
  Map<String, String> renamedLabels = const {};

  bool pauseEnabled = true;
  bool pauseWaitEnabled = true;

  /// Per-day open counts for the pause wait: app id -> (day, count).
  Map<String, ({String day, int count})> pauseCounts = const {};

  bool get loaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    final store = _store;
    if (store == null) return;
    try {
      final raw = await store.read();
      if (raw != null && raw.isNotEmpty) {
        _applyJson(raw);
      }
    } catch (_) {
      // Corrupt or unavailable storage: keep defaults.
    }
    notifyListeners();
  }

  void _applyJson(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return;
    themeId = LcdThemeId.values.firstWhere(
      (e) => e.name == decoded['theme'],
      orElse: () => LcdThemeId.moss,
    );
    themeMode = LcdThemeMode.values.firstWhere(
      (e) => e.name == decoded['themeMode'],
      orElse: () => LcdThemeMode.auto,
    );
    textSize = LcdTextSize.values.firstWhere(
      (e) => e.name == decoded['textSize'],
      orElse: () => LcdTextSize.standard,
    );
    layout = LcdLayout.values.firstWhere(
      (e) => e.name == decoded['layout'],
      orElse: () => LcdLayout.list,
    );
    final essentials = decoded['essentials'];
    if (essentials is List) {
      final seen = <String>{};
      essentialIds = List.unmodifiable(
        essentials.whereType<String>().where(
          (id) => id.isNotEmpty && seen.add(id),
        ),
      );
    }
    final hidden = decoded['hidden'];
    if (hidden is List) {
      hiddenIds = Set.unmodifiable(hidden.whereType<String>());
    }
    final renamed = decoded['renamed'];
    if (renamed is Map) {
      renamedLabels = Map.unmodifiable({
        for (final entry in renamed.entries)
          if (entry.key is String && entry.value is String)
            entry.key as String: entry.value as String,
      });
    }
    pauseEnabled = decoded['pauseEnabled'] != false;
    pauseWaitEnabled = decoded['pauseWaitEnabled'] != false;
    final counts = decoded['pauseCounts'];
    if (counts is Map) {
      pauseCounts = Map.unmodifiable({
        for (final entry in counts.entries)
          if (entry.key is String && entry.value is Map)
            entry.key as String: (
              day: (entry.value['day'] ?? '') as String,
              count: (entry.value['count'] as num?)?.toInt() ?? 0,
            ),
      });
    }
  }

  String toJsonString() {
    return jsonEncode({
      'theme': themeId.name,
      'themeMode': themeMode.name,
      'textSize': textSize.name,
      'layout': layout.name,
      'essentials': essentialIds,
      'hidden': hiddenIds.toList(),
      'renamed': renamedLabels,
      'pauseEnabled': pauseEnabled,
      'pauseWaitEnabled': pauseWaitEnabled,
      'pauseCounts': {
        for (final e in pauseCounts.entries)
          e.key: {'day': e.value.day, 'count': e.value.count},
      },
    });
  }

  Future<void> save() async {
    try {
      await _store?.write(toJsonString());
    } catch (_) {
      // Persistence is best-effort; in-memory state still applies.
    }
  }

  void update(void Function() mutate) {
    mutate();
    notifyListeners();
    unawaited(save());
  }

  void cycleTheme() => update(() {
    final next = (themeId.index + 1) % LcdThemeId.values.length;
    themeId = LcdThemeId.values[next];
  });

  void setTheme(LcdThemeId value) => update(() => themeId = value);

  void cycleThemeMode() => update(() {
    final next = (themeMode.index + 1) % LcdThemeMode.values.length;
    themeMode = LcdThemeMode.values[next];
  });

  void setThemeMode(LcdThemeMode value) => update(() => themeMode = value);

  void cycleTextSize() => update(() {
    final next = (textSize.index + 1) % LcdTextSize.values.length;
    textSize = LcdTextSize.values[next];
  });

  void cycleLayout() => update(() {
    layout = layout == LcdLayout.list ? LcdLayout.grid : LcdLayout.list;
  });

  List<String> getEssentials() => essentialIds;

  bool isEssential(String id) => essentialIds.contains(id);

  /// Appends [id] to essentials if not already present (no duplicates, no cap).
  void addEssential(String id) {
    if (id.isEmpty || essentialIds.contains(id)) return;
    update(() => essentialIds = List.unmodifiable([...essentialIds, id]));
  }

  /// Removes [id] from essentials if present.
  void removeEssential(String id) {
    if (!essentialIds.contains(id)) return;
    update(() {
      essentialIds = List.unmodifiable(essentialIds.where((e) => e != id));
    });
  }

  /// Moves the essential at [from] to [to] within bounds.
  void moveEssential(int from, int to) {
    if (from == to ||
        from < 0 ||
        to < 0 ||
        from >= essentialIds.length ||
        to >= essentialIds.length) {
      return;
    }
    update(() {
      final next = [...essentialIds];
      final item = next.removeAt(from);
      next.insert(to, item);
      essentialIds = List.unmodifiable(next);
    });
  }

  /// Adds [id] as the last essential or removes it if present.
  /// Order is the order apps were chosen; re-adding moves to the end.
  void toggleEssential(String id) {
    if (essentialIds.contains(id)) {
      removeEssential(id);
    } else {
      addEssential(id);
    }
  }

  /// Records one pause-gated open of [id] for today ([day] is a
  /// `YYYY-MM-DD` key) and returns the count including this open.
  int recordPauseOpen(String id, String day) {
    var count = 1;
    update(() {
      final current = pauseCounts[id];
      count = (current != null && current.day == day) ? current.count + 1 : 1;
      pauseCounts = Map.unmodifiable({
        ...pauseCounts,
        id: (day: day, count: count),
      });
    });
    return count;
  }

  bool isHidden(String id) => hiddenIds.contains(id);

  void setHidden(String id, bool hidden) {
    update(() {
      hiddenIds = hidden
          ? Set.unmodifiable({...hiddenIds, id})
          : Set.unmodifiable(hiddenIds.where((e) => e != id));
    });
  }

  /// The label shown for [app]: the user's rename, or the real label.
  String displayLabel(AppEntry app) => renamedLabels[app.id] ?? app.label;

  /// Sets a user label for [id]; an empty value restores the real label.
  void setDisplayLabel(String id, String label) {
    final trimmed = label.trim();
    update(() {
      if (trimmed.isEmpty) {
        renamedLabels = Map.unmodifiable({
          for (final e in renamedLabels.entries)
            if (e.key != id) e.key: e.value,
        });
      } else {
        renamedLabels = Map.unmodifiable({...renamedLabels, id: trimmed});
      }
    });
  }

  /// Drops essentials that are no longer installed. Returns true if changed.
  bool pruneEssentials(Set<String> knownIds) {
    final kept = essentialIds.where(knownIds.contains).toList();
    if (kept.length == essentialIds.length) return false;
    update(() => essentialIds = List.unmodifiable(kept));
    return true;
  }
}
