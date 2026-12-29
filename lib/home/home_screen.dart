import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../about/about_screen.dart';
import '../about/app_info.dart';
import '../apps/app_catalog.dart';
import '../apps/app_drawer.dart';
import '../apps/app_entry.dart';
import '../apps/app_options_screen.dart';
import '../apps/rename_screen.dart';
import '../apps/home_press_source.dart';
import '../battery/battery_source.dart';
import '../clock/clock.dart';
import '../clock/clock_display.dart';
import '../clock/clock_format.dart';
import '../menu/main_menu.dart';
import '../notifications/notification_source.dart';
import '../notifications/notifications_screen.dart';
import '../pause/pause_gate.dart';
import '../pause/pause_screen.dart';
import '../settings/essentials_screen.dart';
import '../settings/retro_settings.dart';
import '../settings/settings_screen.dart';
import '../theme/lcd_theme.dart';
import '../theme/lcd_themes.dart';
import '../volume/volume_screen.dart';
import '../volume/volume_source.dart';
import '../wallpaper/wallpaper_screen.dart';
import '../wallpaper/wallpaper_setter.dart';
import '../widgets/lcd_screen.dart';
import '../widgets/lcd_selectable_row.dart';
import 'essential_icon.dart';

enum _HomeView {
  clock,
  menu,
  apps,
  options,
  rename,
  settings,
  essentials,
  wallpaper,
  volume,
  notifications,
  pause,
  about,
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.clock,
    required this.batterySource,
    required this.appCatalog,
    required this.homePressSource,
    required this.fontLicenceSource,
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
  final RetroSettings? settings;
  final Random? pauseRandom;
  final WallpaperSetter? wallpaperSetter;
  final VolumeSource? volumeSource;
  final NotificationSource? notificationSource;

  static const Key screenKey = Key('lcd-screen');
  static const Key essentialsListKey = Key('home-essentials');
  static const Key essentialsGridKey = Key('home-essentials-grid');
  static const Key noEssentialsKey = Key('home-no-essentials');

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late DateTime _now;
  int? _batteryLevel;
  _HomeView _view = _HomeView.clock;
  MainMenuItem? _selectedMenuItem;
  _HomeView _notificationsReturnView = _HomeView.clock;
  bool _openingSettings = false;
  Timer? _minuteTimer;
  StreamSubscription<int>? _batterySubscription;
  StreamSubscription<void>? _homePressSubscription;
  StreamSubscription<void>? _catalogChangesSubscription;
  List<AppEntry> _homeApps = const [];
  bool _homeAppsLoading = false;
  bool _homeAppsLoadAttempted = false;
  String? _selectedEssentialId;
  bool _launchingEssential = false;
  AppEntry? _pendingPauseApp;
  String _pauseCode = '';
  Duration _pauseWait = Duration.zero;
  bool _pausePassedHandled = false;
  AppEntry? _optionsApp;
  late final Random _pauseRandom;

  @override
  void initState() {
    super.initState();
    _pauseRandom = widget.pauseRandom ?? Random();
    WidgetsBinding.instance.addObserver(this);
    _homePressSubscription = widget.homePressSource.presses.listen(
      (_) => _goHome(),
    );
    _scheduleMinuteTimer();
    _startBattery();
    if (_settings.essentialIds.isNotEmpty) {
      _maybeSubscribeCatalog();
      unawaited(_loadHomeApps());
    }
  }

  void _maybeSubscribeCatalog() {
    // Subscribing is deferred until there are essentials to show, so the
    // drawer remains the only catalog listener in the common case.
    _catalogChangesSubscription ??= widget.appCatalog.changes.listen(
      (_) => unawaited(_loadHomeApps()),
      onError: (Object error, StackTrace stackTrace) {},
    );
  }

  Future<void> _loadHomeApps() async {
    if (_homeAppsLoading) return;
    _homeAppsLoading = true;
    _homeAppsLoadAttempted = true;
    try {
      final apps = sortAppEntries(await widget.appCatalog.loadApps());
      if (!mounted) return;
      // Safely drop essentials that are no longer installed.
      _settings.pruneEssentials({for (final app in apps) app.id});
      setState(() => _homeApps = apps);
    } catch (_) {
      // Keep the last known list (or empty) on failure.
    } finally {
      _homeAppsLoading = false;
    }
  }

  List<AppEntry> _essentialApps() {
    final byId = {for (final app in _homeApps) app.id: app};
    return [
      for (final id in _settings.essentialIds)
        if (byId[id] != null) byId[id]!,
    ];
  }

  void _onEssentialTap(AppEntry app) {
    if (_launchingEssential) return;
    if (_selectedEssentialId == app.id) {
      unawaited(_launchEssential(app));
      return;
    }
    setState(() => _selectedEssentialId = app.id);
  }

  Future<void> _launchEssential(AppEntry app) async {
    if (_launchingEssential) return;
    _launchingEssential = true;
    FocusManager.instance.primaryFocus?.unfocus();
    var launched = false;
    try {
      launched = await widget.appCatalog.launchApp(app);
    } catch (_) {
      launched = false;
    }
    _launchingEssential = false;
    if (!mounted) return;
    if (!launched) {
      await _loadHomeApps();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _homePressSubscription?.cancel();
    _catalogChangesSubscription?.cancel();
    _cancelMinuteTimer();
    _stopBattery();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        if (!mounted) {
          return;
        }
        setState(_scheduleMinuteTimer);
        _startBattery();
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _cancelMinuteTimer();
        _stopBattery();
        _goHome();
    }
  }

  void _requestPause(AppEntry app) {
    final settings = _settings;
    final count = settings.recordPauseOpen(
      app.id,
      pauseDayKey(widget.clock.now()),
    );
    setState(() {
      _pendingPauseApp = app;
      _pauseCode = generatePauseCode(_pauseRandom);
      _pauseWait = pauseWaitForCount(
        count,
        waitEnabled: settings.pauseWaitEnabled,
      );
      _pausePassedHandled = false;
      _view = _HomeView.pause;
    });
  }

  Future<void> _onPausePassed() async {
    if (_pausePassedHandled) return;
    _pausePassedHandled = true;
    final app = _pendingPauseApp;
    if (app == null) return;
    var launched = false;
    try {
      launched = await widget.appCatalog.launchApp(app);
    } catch (_) {
      launched = false;
    }
    if (!mounted) return;
    if (launched) {
      _goHome();
    } else {
      setState(() => _view = _HomeView.apps);
    }
  }

  void _openOptions(AppEntry app) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _optionsApp = app;
      _view = _HomeView.options;
    });
  }

  Future<void> _openFromOptions(AppEntry app) async {
    if (shouldPause(_settings, app)) {
      _requestPause(app);
      return;
    }
    var launched = false;
    try {
      launched = await widget.appCatalog.launchApp(app);
    } catch (_) {
      launched = false;
    }
    if (!mounted) return;
    if (launched) {
      _goHome();
    } else {
      setState(() => _view = _HomeView.apps);
    }
  }

  void _toggleHiddenFromOptions() {
    final app = _optionsApp;
    if (app == null) return;
    _settings.setHidden(app.id, !_settings.isHidden(app.id));
    setState(() {
      _optionsApp = null;
      _view = _HomeView.apps;
    });
  }

  void _saveRename(String name) {
    final app = _optionsApp;
    if (app == null) return;
    _settings.setDisplayLabel(app.id, name);
    setState(() {
      _optionsApp = null;
      _view = _HomeView.apps;
    });
  }

  void _openMenu() {
    if (_view != _HomeView.clock) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _selectedMenuItem = null;
      _view = _HomeView.menu;
    });
  }

  void _goHome() {
    if (!mounted) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    if (_view == _HomeView.clock &&
        _selectedMenuItem == null &&
        _selectedEssentialId == null) {
      return;
    }
    setState(() {
      _view = _HomeView.clock;
      _selectedMenuItem = null;
      _selectedEssentialId = null;
      _optionsApp = null;
    });
  }

  void _goBack() {
    switch (_view) {
      case _HomeView.clock:
        break;
      case _HomeView.menu:
        _goHome();
      case _HomeView.apps:
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() {
          _view = _HomeView.menu;
          _selectedMenuItem = MainMenuItem.apps;
        });
      case _HomeView.settings:
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() {
          _view = _HomeView.menu;
          _selectedMenuItem = MainMenuItem.settings;
        });
      case _HomeView.essentials:
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _view = _HomeView.settings);
      case _HomeView.wallpaper:
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _view = _HomeView.settings);
      case _HomeView.volume:
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _view = _HomeView.settings);
      case _HomeView.notifications:
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _view = _notificationsReturnView);
      case _HomeView.pause:
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() {
          _pendingPauseApp = null;
          _view = _HomeView.apps;
        });
      case _HomeView.options:
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() {
          _optionsApp = null;
          _view = _HomeView.apps;
        });
      case _HomeView.rename:
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _view = _HomeView.options);
      case _HomeView.about:
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() {
          _view = _HomeView.menu;
          _selectedMenuItem = MainMenuItem.about;
        });
    }
  }

  void _onMenuItemTap(MainMenuItem item) {
    if (_selectedMenuItem == item) {
      unawaited(_activateMenuItem(item));
      return;
    }
    setState(() => _selectedMenuItem = item);
  }

  void _activateSelectedMenuItem() {
    final item = _selectedMenuItem;
    if (_view != _HomeView.menu || item == null) {
      return;
    }
    unawaited(_activateMenuItem(item));
  }

  Future<void> _activateMenuItem(MainMenuItem item) async {
    switch (item) {
      case MainMenuItem.apps:
        setState(() {
          _selectedMenuItem = MainMenuItem.apps;
          _view = _HomeView.apps;
        });
      case MainMenuItem.settings:
        setState(() {
          _selectedMenuItem = MainMenuItem.settings;
          _view = _HomeView.settings;
        });
      case MainMenuItem.about:
        setState(() {
          _selectedMenuItem = MainMenuItem.about;
          _view = _HomeView.about;
        });
      case MainMenuItem.phoneSettings:
        await _openPhoneSettings();
    }
  }

  Future<void> _openPhoneSettings() async {
    if (_openingSettings) {
      return;
    }
    _openingSettings = true;
    var opened = false;
    try {
      opened = await widget.appCatalog.openSettings();
    } catch (_) {
      opened = false;
    }
    _openingSettings = false;
    if (!mounted) {
      return;
    }
    if (opened) {
      _goHome();
    }
  }

  void _scheduleMinuteTimer() {
    _minuteTimer?.cancel();
    _now = widget.clock.now();
    _minuteTimer = Timer(durationUntilNextMinute(_now), _onMinuteBoundary);
  }

  void _onMinuteBoundary() {
    if (!mounted) {
      return;
    }
    setState(_scheduleMinuteTimer);
  }

  void _cancelMinuteTimer() {
    _minuteTimer?.cancel();
    _minuteTimer = null;
  }

  void _startBattery() {
    if (_batterySubscription != null) {
      return;
    }
    _batterySubscription = widget.batterySource.levels.listen(
      _onBatteryLevel,
      onError: _onBatteryError,
    );
  }

  void _stopBattery() {
    final subscription = _batterySubscription;
    _batterySubscription = null;
    subscription?.cancel();
  }

  void _onBatteryLevel(int level) {
    final clamped = _clampPercentage(level);
    if (!mounted || clamped == _batteryLevel) {
      return;
    }
    setState(() => _batteryLevel = clamped);
  }

  void _onBatteryError(Object error, StackTrace stackTrace) {
    // Missing or invalid readings keep the last valid percentage; with no
    // earlier reading the display stays at "--%".
  }

  RetroSettings get _settings => widget.settings ?? _fallbackSettings;
  static final RetroSettings _fallbackSettings = RetroSettings();

  void _openWallpaper() {
    setState(() => _view = _HomeView.wallpaper);
  }

  void _openVolume() {
    setState(() => _view = _HomeView.volume);
  }

  void _openNotifications({required _HomeView returnTo}) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _notificationsReturnView = returnTo;
      _view = _HomeView.notifications;
    });
  }

  void _openEssentials() {
    setState(() => _view = _HomeView.essentials);
  }

  String _statusTime(bool use24HourFormat) =>
      formatClockTime(_now, use24HourFormat: use24HourFormat);

  Widget _buildEssentials(BuildContext context) {
    return AnimatedBuilder(
      animation: _settings,
      builder: (context, _) {
        final settings = _settings;
        if (settings.essentialIds.isNotEmpty) {
          _maybeSubscribeCatalog();
        } else {
          _catalogChangesSubscription?.cancel();
          _catalogChangesSubscription = null;
        }
        if (settings.essentialIds.isEmpty) {
          _homeAppsLoadAttempted = false;
          return Center(
            child: Text(
              'MENU > SETTINGS > ESSENTIALS',
              key: HomeScreen.noEssentialsKey,
              textAlign: TextAlign.center,
              style: LcdTheme.style(context, LcdTypography.message),
            ),
          );
        }
        // Asked for essentials but the catalog has not arrived yet: schedule
        // one guarded load after build instead of firing on every rebuild.
        if (_homeApps.isEmpty && !_homeAppsLoadAttempted && !_homeAppsLoading) {
          _homeAppsLoadAttempted = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) unawaited(_loadHomeApps());
          });
        }
        if (_homeApps.isEmpty && _homeAppsLoading) {
          return Center(
            child: Text(
              'LOADING',
              style: LcdTheme.style(context, LcdTypography.message),
            ),
          );
        }
        final apps = _essentialApps();
        if (apps.isEmpty) {
          return Center(
            child: Text(
              'NO ESSENTIALS FOUND',
              key: HomeScreen.noEssentialsKey,
              textAlign: TextAlign.center,
              style: LcdTheme.style(context, LcdTypography.message),
            ),
          );
        }
        if (settings.layout == LcdLayout.grid) {
          return _buildEssentialsGrid(context, apps);
        }
        return ListView.builder(
          key: HomeScreen.essentialsListKey,
          padding: EdgeInsets.zero,
          itemCount: apps.length,
          itemBuilder: (context, index) {
            final app = apps[index];
            return LcdSelectableRow(
              key: ValueKey<String>('home-essential-${app.id}'),
              leading: '${index + 1}',
              label: _settings.displayLabel(app),
              selected: _selectedEssentialId == app.id,
              onTap: () => _onEssentialTap(app),
            );
          },
        );
      },
    );
  }

  Widget _buildEssentialsGrid(BuildContext context, List<AppEntry> apps) {
    final colors = LcdTheme.of(context);
    return GridView.builder(
      key: HomeScreen.essentialsGridKey,
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 64,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: apps.length,
      itemBuilder: (context, index) {
        final app = apps[index];
        final selected = _selectedEssentialId == app.id;
        final semanticLabel = '${index + 1} ${_settings.displayLabel(app)}';
        return Semantics(
          container: true,
          button: true,
          selected: selected,
          label: semanticLabel,
          onTap: () => _onEssentialTap(app),
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _onEssentialTap(app),
            child: Container(
              decoration: BoxDecoration(
                color: selected ? colors.ink : colors.glass,
                border: Border.all(color: colors.ink, width: 2),
              ),
              padding: const EdgeInsets.all(8),
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  EssentialIcon(
                    key: ValueKey<String>('home-essential-icon-${app.id}'),
                    seed: app.id,
                    color: selected ? colors.glass : colors.ink,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      semanticLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: LcdTheme.style(
                        context,
                        LcdTypography.appList,
                      ).copyWith(color: selected ? colors.glass : colors.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final use24HourFormat = MediaQuery.alwaysUse24HourFormatOf(context);
    final colors = LcdTheme.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: LcdSystemUi.overlayStyleFor(colors),
      child: PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) {
            _goBack();
          }
        },
        child: Scaffold(
          key: HomeScreen.screenKey,
          backgroundColor: colors.glass,
          resizeToAvoidBottomInset: true,
          body: SafeArea(bottom: false, child: _buildView(use24HourFormat)),
        ),
      ),
    );
  }

  Widget _buildView(bool use24HourFormat) {
    final statusTime = _statusTime(use24HourFormat);
    switch (_view) {
      case _HomeView.clock:
        return LcdScreen(
          title: 'RETROPHONE',
          statusTime: statusTime,
          batteryLevel: _batteryLevel,
          leftLabel: 'Menu',
          onLeftPressed: _openMenu,
          onStatusTap: () => _openNotifications(returnTo: _HomeView.clock),
          child: Column(
            children: [
              Expanded(
                flex: 3,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 24,
                    ),
                    child: ClockDisplay(
                      now: _now,
                      use24HourFormat: use24HourFormat,
                      batteryLevel: _batteryLevel,
                    ),
                  ),
                ),
              ),
              Container(
                height: 2,
                width: double.infinity,
                color: LcdTheme.of(context).ink,
              ),
              Expanded(flex: 4, child: _buildEssentials(context)),
            ],
          ),
        );
      case _HomeView.menu:
        return LcdScreen(
          title: 'MENU',
          statusTime: statusTime,
          batteryLevel: _batteryLevel,
          leftLabel: 'Select',
          onLeftPressed: _activateSelectedMenuItem,
          rightLabel: 'Back',
          onRightPressed: _goBack,
          child: MainMenu(
            selectedItem: _selectedMenuItem,
            onTapItem: _onMenuItemTap,
          ),
        );
      case _HomeView.apps:
        return LcdScreen(
          title: 'APPS',
          statusTime: statusTime,
          batteryLevel: _batteryLevel,
          showSoftKeys: false,
          child: AppDrawer(
            catalog: widget.appCatalog,
            onBack: _goBack,
            onLaunchSucceeded: _goHome,
            shouldPauseApp: (app) => shouldPause(_settings, app),
            onPauseRequested: _requestPause,
            settings: _settings,
            onOptionsRequested: _openOptions,
          ),
        );
      case _HomeView.settings:
        return LcdScreen(
          title: 'SETTINGS',
          statusTime: statusTime,
          batteryLevel: _batteryLevel,
          rightLabel: 'Back',
          onRightPressed: _goBack,
          child: SettingsScreen(
            settings: _settings,
            onEssentialsTap: _openEssentials,
            onWallpaperTap: _openWallpaper,
            onVolumeTap: _openVolume,
            onNotificationsTap: () =>
                _openNotifications(returnTo: _HomeView.settings),
          ),
        );
      case _HomeView.essentials:
        return LcdScreen(
          title: 'ESSENTIALS',
          statusTime: statusTime,
          batteryLevel: _batteryLevel,
          rightLabel: 'Back',
          onRightPressed: _goBack,
          child: EssentialsScreen(
            catalog: widget.appCatalog,
            settings: _settings,
          ),
        );
      case _HomeView.wallpaper:
        return LcdScreen(
          title: 'LOCK WALLPAPER',
          statusTime: statusTime,
          batteryLevel: _batteryLevel,
          rightLabel: 'Back',
          onRightPressed: _goBack,
          child: WallpaperScreen(
            random: _pauseRandom,
            setter: widget.wallpaperSetter ?? const PlatformWallpaperSetter(),
          ),
        );
      case _HomeView.volume:
        return LcdScreen(
          title: 'VOLUME PANEL',
          statusTime: statusTime,
          batteryLevel: _batteryLevel,
          rightLabel: 'Back',
          onRightPressed: _goBack,
          child: VolumeScreen(
            source: widget.volumeSource ?? const PlatformVolumeSource(),
          ),
        );
      case _HomeView.notifications:
        return LcdScreen(
          title: 'NOTIFICATIONS',
          statusTime: statusTime,
          batteryLevel: _batteryLevel,
          rightLabel: 'Back',
          onRightPressed: _goBack,
          child: NotificationsScreen(
            source:
                widget.notificationSource ?? const PlatformNotificationSource(),
          ),
        );
      case _HomeView.pause:
        return LcdScreen(
          title: 'PAUSE',
          statusTime: statusTime,
          batteryLevel: _batteryLevel,
          rightLabel: 'Back',
          onRightPressed: _goBack,
          child: PauseScreen(
            code: _pauseCode,
            wait: _pauseWait,
            onPassed: _onPausePassed,
            onCancel: _goBack,
          ),
        );
      case _HomeView.options:
        final optionsApp = _optionsApp;
        return LcdScreen(
          title: optionsApp == null
              ? 'OPTIONS'
              : _settings.displayLabel(optionsApp).toUpperCase(),
          statusTime: statusTime,
          batteryLevel: _batteryLevel,
          rightLabel: 'Back',
          onRightPressed: _goBack,
          child: optionsApp == null
              ? const SizedBox.shrink()
              : AppOptionsScreen(
                  app: optionsApp,
                  settings: _settings,
                  onOpen: () => unawaited(_openFromOptions(optionsApp)),
                  onToggleHidden: _toggleHiddenFromOptions,
                  onRename: () => setState(() => _view = _HomeView.rename),
                ),
        );
      case _HomeView.rename:
        final renameApp = _optionsApp;
        return LcdScreen(
          title: 'RENAME',
          statusTime: statusTime,
          batteryLevel: _batteryLevel,
          showSoftKeys: false,
          child: renameApp == null
              ? const SizedBox.shrink()
              : RenameScreen(
                  app: renameApp,
                  settings: _settings,
                  onSave: _saveRename,
                  onBack: _goBack,
                ),
        );
      case _HomeView.about:
        return LcdScreen(
          title: 'ABOUT',
          statusTime: statusTime,
          batteryLevel: _batteryLevel,
          rightLabel: 'Back',
          onRightPressed: _goBack,
          child: AboutScreen(licenceSource: widget.fontLicenceSource),
        );
    }
  }
}

int _clampPercentage(int value) {
  if (value < 0) {
    return 0;
  }
  if (value > 100) {
    return 100;
  }
  return value;
}
