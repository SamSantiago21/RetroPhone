import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:retro_phone/apps/app_entry.dart';
import 'package:retro_phone/pause/pause_gate.dart';
import 'package:retro_phone/settings/retro_settings.dart';

const _maps = AppEntry(
  label: 'Maps',
  packageName: 'com.example.maps',
  activityName: '.Main',
);
const _dialer = AppEntry(
  label: 'Phone',
  packageName: 'com.google.android.dialer',
  activityName: '.Main',
);
const _ownSettings = AppEntry(
  label: 'Settings',
  packageName: 'com.android.settings',
  activityName: '.Settings',
);
const _settingsFallback = AppEntry(
  label: 'Settings',
  packageName: 'com.android.settings',
);

void main() {
  RetroSettings settings() => RetroSettings(store: MemorySettingsStore());

  test('non-essential apps are gated when pause is on', () {
    expect(shouldPause(settings(), _maps), isTrue);
  });

  test('pause can be turned off', () {
    final s = settings()..pauseEnabled = false;
    expect(shouldPause(s, _maps), isFalse);
  });

  test('essentials are never gated', () {
    final s = settings()..essentialIds = [_maps.id];
    expect(shouldPause(s, _maps), isFalse);
  });

  test('dialer, Settings and the fallback are never gated', () {
    final s = settings();
    expect(isPauseExempt(_dialer), isTrue);
    expect(shouldPause(s, _dialer), isFalse);
    expect(isPauseExempt(_ownSettings), isTrue);
    expect(shouldPause(s, _ownSettings), isFalse);
    expect(isPauseExempt(_settingsFallback), isTrue);
    expect(shouldPause(s, _settingsFallback), isFalse);
  });

  test('wait grows with repeats, can be off, and is capped', () {
    expect(pauseWaitForCount(1, waitEnabled: true), Duration.zero);
    expect(
      pauseWaitForCount(2, waitEnabled: true),
      const Duration(seconds: 20),
    );
    expect(
      pauseWaitForCount(5, waitEnabled: true),
      const Duration(seconds: 80),
    );
    expect(
      pauseWaitForCount(100, waitEnabled: true),
      const Duration(seconds: 300),
    );
    expect(pauseWaitForCount(5, waitEnabled: false), Duration.zero);
  });

  test('generated codes are four digits', () {
    final random = Random(7);
    for (var i = 0; i < 20; i++) {
      expect(generatePauseCode(random), matches(RegExp(r'^\d{4}$')));
    }
  });

  test('daily counts reset on a new day', () {
    final s = settings();
    expect(s.recordPauseOpen(_maps.id, '2026-12-29'), 1);
    expect(s.recordPauseOpen(_maps.id, '2026-12-29'), 2);
    expect(s.recordPauseOpen(_maps.id, '2026-12-30'), 1);
  });
}
