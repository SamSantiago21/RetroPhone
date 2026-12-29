import 'dart:math';

import '../apps/app_entry.dart';
import '../settings/retro_settings.dart';

/// Packages and roles that must never be gated by pause: the phone
/// dialer, system Settings, RetroPhone itself and (implicitly, via the
/// Settings fallback entry) anything launched with ACTION_SETTINGS.
const Set<String> pauseExemptPackages = {
  'com.android.settings',
  'com.example.retro_phone',
  'com.android.dialer',
  'com.google.android.dialer',
  'com.android.server.telecom',
};

bool isPauseExempt(AppEntry app) {
  return app.isSettingsFallback ||
      pauseExemptPackages.contains(app.packageName) ||
      app.packageName.toLowerCase().contains('dialer');
}

/// Whether opening [app] must go through the pause screen.
bool shouldPause(RetroSettings settings, AppEntry app) {
  return settings.pauseEnabled &&
      !settings.isEssential(app.id) &&
      !isPauseExempt(app);
}

/// Optional wait before the code can be typed. The first open of the
/// day has no wait; repeats add 20 seconds each, capped at 5 minutes.
Duration pauseWaitForCount(int countToday, {required bool waitEnabled}) {
  if (!waitEnabled || countToday <= 1) return Duration.zero;
  final seconds = (countToday - 1) * 20;
  return Duration(seconds: seconds > 300 ? 300 : seconds);
}

/// A random 4-digit code, including leading zeros.
String generatePauseCode(Random random) {
  return random.nextInt(10000).toString().padLeft(4, '0');
}

String pauseDayKey(DateTime now) {
  final month = now.month.toString().padLeft(2, '0');
  final day = now.day.toString().padLeft(2, '0');
  return '${now.year}-$month-$day';
}
