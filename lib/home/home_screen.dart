import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../about/about_screen.dart';
import '../about/app_info.dart';
import '../apps/app_catalog.dart';
import '../apps/app_drawer.dart';
import '../apps/home_press_source.dart';
import '../battery/battery_source.dart';
import '../clock/clock.dart';
import '../clock/clock_display.dart';
import '../clock/clock_format.dart';
import '../menu/main_menu.dart';
import '../theme/lcd_theme.dart';
import 'soft_key_bar.dart';

enum _HomeView { clock, menu, apps, about }

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.clock,
    required this.batterySource,
    required this.appCatalog,
    required this.homePressSource,
    required this.fontLicenceSource,
  });

  final Clock clock;
  final BatterySource batterySource;
  final AppCatalog appCatalog;
  final HomePressSource homePressSource;
  final FontLicenceSource fontLicenceSource;

  static const Key screenKey = Key('lcd-screen');

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late DateTime _now;
  int? _batteryLevel;
  _HomeView _view = _HomeView.clock;
  MainMenuItem? _selectedMenuItem;
  bool _openingSettings = false;
  Timer? _minuteTimer;
  StreamSubscription<int>? _batterySubscription;
  StreamSubscription<void>? _homePressSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _homePressSubscription = widget.homePressSource.presses.listen(
      (_) => _goHome(),
    );
    _scheduleMinuteTimer();
    _startBattery();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _homePressSubscription?.cancel();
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
    if (_view == _HomeView.clock && _selectedMenuItem == null) {
      return;
    }
    setState(() {
      _view = _HomeView.clock;
      _selectedMenuItem = null;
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

  @override
  Widget build(BuildContext context) {
    final use24HourFormat = MediaQuery.alwaysUse24HourFormatOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: LcdSystemUi.overlayStyle,
      child: PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) {
            _goBack();
          }
        },
        child: Scaffold(
          key: HomeScreen.screenKey,
          backgroundColor: LcdPalette.glass,
          resizeToAvoidBottomInset: true,
          body: SafeArea(bottom: false, child: _buildView(use24HourFormat)),
        ),
      ),
    );
  }

  Widget _buildView(bool use24HourFormat) {
    switch (_view) {
      case _HomeView.clock:
        return Column(
          children: [
            Expanded(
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
            SoftKeyBar(leftLabel: 'Menu', onLeftPressed: _openMenu),
          ],
        );
      case _HomeView.menu:
        return Column(
          children: [
            Expanded(
              child: MainMenu(
                selectedItem: _selectedMenuItem,
                onTapItem: _onMenuItemTap,
              ),
            ),
            SoftKeyBar(
              leftLabel: 'Select',
              onLeftPressed: _activateSelectedMenuItem,
              rightLabel: 'Back',
              onRightPressed: _goBack,
            ),
          ],
        );
      case _HomeView.apps:
        return AppDrawer(
          catalog: widget.appCatalog,
          onBack: _goBack,
          onLaunchSucceeded: _goHome,
        );
      case _HomeView.about:
        return Column(
          children: [
            Expanded(
              child: AboutScreen(licenceSource: widget.fontLicenceSource),
            ),
            SoftKeyBar(rightLabel: 'Back', onRightPressed: _goBack),
          ],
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
