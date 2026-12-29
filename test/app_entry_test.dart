import 'package:flutter_test/flutter_test.dart';

import 'package:retro_phone/apps/app_entry.dart';

void main() {
  group('sortAppEntries', () {
    test('sorts A-Z case-insensitively with deterministic tie-breakers', () {
      const apps = [
        AppEntry(
          label: 'maps',
          packageName: 'p.maps',
          activityName: '.MapsActivity',
        ),
        AppEntry(label: 'Settings', packageName: 'com.android.settings'),
        AppEntry(
          label: 'Calendar',
          packageName: 'p.cal',
          activityName: '.CalActivity',
        ),
        AppEntry(
          label: 'Calendar',
          packageName: 'a.cal',
          activityName: '.CalActivity',
        ),
        AppEntry(
          label: 'camera',
          packageName: 'p.cam',
          activityName: '.CamActivity',
        ),
      ];

      final sorted = sortAppEntries(apps);

      expect(sorted.map((app) => '${app.label}|${app.packageName}'), [
        'Calendar|a.cal',
        'Calendar|p.cal',
        'camera|p.cam',
        'maps|p.maps',
        'Settings|com.android.settings',
      ]);
      expect(apps.first.label, 'maps');
    });

    test('handles empty and single-entry lists', () {
      expect(sortAppEntries(const []), isEmpty);
      const app = AppEntry(label: 'Maps', packageName: 'p.maps');
      expect(sortAppEntries([app]), [app]);
    });
  });

  group('filterAppEntries', () {
    const apps = [
      AppEntry(
        label: 'Calendar',
        packageName: 'p.cal',
        activityName: '.CalActivity',
      ),
      AppEntry(
        label: 'Camera',
        packageName: 'p.cam',
        activityName: '.CamActivity',
      ),
      AppEntry(label: 'Settings', packageName: 'com.android.settings'),
    ];

    test('matches labels case-insensitively while preserving order', () {
      expect(filterAppEntries(apps, 'CAL').map((app) => app.label), [
        'Calendar',
      ]);
      expect(filterAppEntries(apps, 'ca').map((app) => app.label), [
        'Calendar',
        'Camera',
      ]);
      expect(filterAppEntries(apps, 'SET').map((app) => app.label), [
        'Settings',
      ]);
    });

    test('trims the query and returns all apps for a blank query', () {
      expect(filterAppEntries(apps, '  set  ').map((app) => app.label), [
        'Settings',
      ]);
      expect(filterAppEntries(apps, '   '), apps);
      expect(filterAppEntries(apps, 'missing'), isEmpty);
    });
  });

  group('AppEntry.fromPlatform', () {
    test('parses normal and Settings fallback entries', () {
      expect(
        AppEntry.fromPlatform(<String, Object?>{
          'label': ' Calendar ',
          'package': ' com.calendar ',
          'activity': ' com.calendar.Main ',
        }),
        const AppEntry(
          label: 'Calendar',
          packageName: 'com.calendar',
          activityName: 'com.calendar.Main',
        ),
      );

      final fallback = AppEntry.fromPlatform(<String, Object?>{
        'label': 'Settings',
        'package': 'com.android.settings',
        'activity': null,
      });
      expect(
        fallback,
        const AppEntry(label: 'Settings', packageName: 'com.android.settings'),
      );
      expect(fallback.isSettingsFallback, isTrue);
    });

    test('treats an empty activity as the Settings fallback', () {
      final entry = AppEntry.fromPlatform(<String, Object?>{
        'label': 'Settings',
        'package': 'com.android.settings',
        'activity': '',
      });
      expect(entry.isSettingsFallback, isTrue);
    });

    test('rejects malformed entries', () {
      expect(() => AppEntry.fromPlatform(null), throwsFormatException);
      expect(
        () => AppEntry.fromPlatform(<String, Object?>{'package': 'p'}),
        throwsFormatException,
      );
      expect(
        () => AppEntry.fromPlatform(<String, Object?>{
          'label': 'Maps',
          'activity': '.Maps',
        }),
        throwsFormatException,
      );
      expect(
        () => AppEntry.fromPlatform(<String, Object?>{
          'label': 'Maps',
          'package': 'p.maps',
          'activity': 5,
        }),
        throwsFormatException,
      );
    });
  });
}
