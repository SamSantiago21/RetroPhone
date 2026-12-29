import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'about/app_info.dart';
import 'apps/app_catalog.dart';
import 'apps/home_press_source.dart';
import 'battery/battery_source.dart';
import 'clock/clock.dart';
import 'home/home_screen.dart';
import 'notifications/notification_source.dart';
import 'settings/retro_settings.dart';
import 'theme/lcd_theme.dart';
import 'theme/lcd_themes.dart';
import 'volume/volume_source.dart';
import 'wallpaper/wallpaper_setter.dart';

class RetroPhoneApp extends StatefulWidget {
  const RetroPhoneApp({
    super.key,
    this.clock = const SystemClock(),
    this.batterySource = const EventChannelBatterySource(),
    this.appCatalog = const PlatformAppCatalog(),
    this.homePressSource = const PlatformHomePressSource(),
    this.fontLicenceSource = const AssetFontLicenceSource(),
    this.settingsStore,
    this.settings,
    this.pauseRandom,
    this.wallpaperSetter,
    this.volumeSource,
    this.notificationSource,
  });

  final Clock clock;
  final BatterySource batterySource;
  final AppCatalog appCatalog;
  final HomePressSource homePressSource;
  final FontLicenceSource fontLicenceSource;
  final SettingsStore? settingsStore;
  final RetroSettings? settings;
  final Random? pauseRandom;
  final WallpaperSetter? wallpaperSetter;
  final VolumeSource? volumeSource;
  final NotificationSource? notificationSource;

  @override
  State<RetroPhoneApp> createState() => _RetroPhoneAppState();
}

class _RetroPhoneAppState extends State<RetroPhoneApp>
    with WidgetsBindingObserver {
  late final RetroSettings _settings;
  late Brightness _platformBrightness;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _platformBrightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    _settings =
        widget.settings ??
        RetroSettings(
          store: widget.settingsStore ?? const PlatformSettingsStore(),
        );
    unawaited(_settings.load());
  }

  @override
  void didChangePlatformBrightness() {
    final next = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    if (next != _platformBrightness && mounted) {
      setState(() => _platformBrightness = next);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (widget.settings == null) {
      _settings.dispose();
    }
    super.dispose();
  }

  Brightness _effectiveBrightness(BuildContext context) {
    final platform =
        MediaQuery.maybePlatformBrightnessOf(context) ?? _platformBrightness;
    return switch (_settings.themeMode) {
      LcdThemeMode.auto => platform,
      LcdThemeMode.light => Brightness.light,
      LcdThemeMode.dark => Brightness.dark,
    };
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _settings,
      builder: (context, _) {
        final brightness = _effectiveBrightness(context);
        return MaterialApp(
          title: AppInfo.name,
          debugShowCheckedModeBanner: false,
          themeAnimationDuration: Duration.zero,
          theme: buildLcdTheme(
            themeId: _settings.themeId,
            textSize: _settings.textSize,
            brightness: brightness,
          ),
          home: HomeScreen(
            clock: widget.clock,
            batterySource: widget.batterySource,
            appCatalog: widget.appCatalog,
            homePressSource: widget.homePressSource,
            fontLicenceSource: widget.fontLicenceSource,
            settings: _settings,
            pauseRandom: widget.pauseRandom,
            wallpaperSetter: widget.wallpaperSetter,
            volumeSource: widget.volumeSource,
            notificationSource: widget.notificationSource,
          ),
        );
      },
    );
  }
}
