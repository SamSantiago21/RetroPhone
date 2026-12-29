# RetroPhone agent notes

## Stack

- Flutter app, single package; Kotlin only for Android APIs behind platform channels. No root.
- Import `package:material_ui/material_ui.dart` (the Material library republished on pub.dev), not `package:flutter/material.dart` — the whole codebase does this.
- The only runtime dependency is `material_ui`. Justify any new dependency before adding it.
- No ads, payments, analytics or network access. No codegen and no CI — nothing to regenerate after edits.

## Commands

- After changes: `flutter analyze`, then `flutter test`. Single file: `flutter test test/pause_gate_test.dart`.
- `flutter analyze` excludes `android/**`: Kotlin is only compiled by a real `flutter run`/`flutter build`, never checked by analyze.
- `flutter run` on a connected phone to check results; release is signed with debug keys, so `--release` works too.

## Architecture

- Entry: `lib/main.dart` → `RetroPhoneApp` (`lib/app.dart`), which builds `HomeScreen` and rebuilds it when `RetroSettings` changes.
- This is an Android HOME launcher: the manifest's HOME intent filter, `singleTop` and `taskAffinity=""` are what make it one; home presses arrive from `MainActivity.onNewIntent` over the `retro_phone/launcher` channel.
- Platform channels are named `retro_phone/*` (battery, apps, apps/changes, launcher, settings, wallpaper, volume, volume/changes, notifications, notifications/changes). Each has one Kotlin handler class in `android/app/src/main/kotlin/com/example/retro_phone/`, registered in `MainActivity.configureFlutterEngine`. Channel name strings exist in both MainActivity and the Dart side — change them together.
- Widgets never call channels directly: `Clock`, `BatterySource`, `AppCatalog`, `HomePressSource`, `SettingsStore`, `WallpaperSetter`, `VolumeSource`, `NotificationSource` are injected from the top; tests inject fakes from `test/support/fakes.dart` and a seeded `Random` (e.g. `Random(42)`) for pause tests.
- `VolumeKeyService` is an approved `AccessibilityService` (`BIND_ACCESSIBILITY_SERVICE`) restricted to volume keys only (`canRetrieveWindowContent="false"`, no accessibility event types). It draws the retro panel itself as a `TYPE_ACCESSIBILITY_OVERLAY` using the active theme from SharedPreferences (no `SYSTEM_ALERT_WINDOW` permission), passes keys through during calls/ringing/errors, and respects Do Not Disturb without crashing.
- `RetroNotificationService` is an approved `NotificationListenerService` (`BIND_NOTIFICATION_LISTENER_SERVICE`) that exposes active notifications in memory only (signal-only change stream) and never stores or logs notification contents.
- Settings: `RetroSettings` (a ChangeNotifier) is persisted as one JSON blob via the `retro_phone/settings` channel into SharedPreferences (Kotlin). New fields must be added to both `_applyJson` and `toJsonString` and must tolerate missing or corrupt data (fall back to defaults).
- Theme: the two LCD colours ride a `LcdColors` ThemeExtension. Read colours with `LcdTheme.of(context)`, never the `LcdPalette` constants (those are the Moss defaults only). Its `lerp` snaps instead of blending — keep everything hard-edged.

## Rules

- First give a plan: files to change and why. Wait for approval.
- Never block calls, system Settings or changing the Home app. Concretely: `lib/pause/pause_gate.dart` exempts the dialer, Settings and RetroPhone itself from the pause gate — keep it that way.
- Explain each Android manifest change in one or two lines.
- Manifest facts that must not regress: the launcher wiring (HOME intent filter, `singleTop`, `taskAffinity=""`); the `queries` block (MAIN/LAUNCHER + SETTINGS intents) — without it Android 11+ package visibility silently hides apps from the list and breaks the Settings shortcut; the only permission is SET_WALLPAPER (lock screen only).
- Design: two-colour LCD, pixel font Silkscreen Regular (SIL OFL 1.1; licence at `assets/fonts/OFL.txt`), softkeys and list menus, no gradients or smooth animations.
- SmarterPhone is a feature reference only. Use an original name, icons, art and code.
- After building, run `flutter analyze` and `flutter test`, and tell the user how to check the result on their phone.
