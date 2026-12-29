import 'dart:async';

import 'package:retro_phone/about/app_info.dart';
import 'package:retro_phone/apps/app_catalog.dart';
import 'package:retro_phone/apps/app_entry.dart';
import 'package:retro_phone/apps/home_press_source.dart';
import 'package:retro_phone/battery/battery_source.dart';
import 'package:retro_phone/clock/clock.dart';

class FakeClock implements Clock {
  FakeClock(this._now);

  DateTime _now;

  @override
  DateTime now() => _now;

  void advance(Duration duration) {
    _now = _now.add(duration);
  }
}

class FakeBatterySource implements BatterySource {
  FakeBatterySource() {
    _controller = StreamController<int>.broadcast(
      sync: true,
      onListen: () {
        listenCount++;
        activeListeners++;
      },
      onCancel: () {
        cancelCount++;
        activeListeners--;
      },
    );
  }

  late final StreamController<int> _controller;

  int listenCount = 0;
  int cancelCount = 0;
  int activeListeners = 0;

  @override
  Stream<int> get levels => _controller.stream;

  void emit(int level) {
    _controller.add(level);
  }

  void emitError([Object error = 'BATTERY_UNAVAILABLE']) {
    _controller.addError(error);
  }

  Future<void> close() => _controller.close();
}

class FakeAppCatalog implements AppCatalog {
  FakeAppCatalog({
    List<AppEntry> apps = const [],
    this.launchResult = true,
    this.settingsResult = true,
  }) : _apps = List<AppEntry>.of(apps) {
    _changes = StreamController<void>.broadcast(
      sync: true,
      onListen: () {
        changeListenCount++;
        activeChangeListeners++;
      },
      onCancel: () {
        cancelCount++;
        activeChangeListeners--;
      },
    );
  }

  List<AppEntry> _apps;
  bool launchResult;
  bool settingsResult;
  bool failLoads = false;
  Object loadError = StateError('load failed');
  Object? launchError;
  Object? settingsError;
  bool holdLoads = false;
  bool holdSettings = false;
  int loadCount = 0;
  int openSettingsCount = 0;
  int changeListenCount = 0;
  int cancelCount = 0;
  int activeChangeListeners = 0;
  final List<AppEntry> launchedApps = [];
  final List<Completer<List<AppEntry>>> _heldLoads = [];
  final List<Completer<bool>> _heldSettings = [];
  late final StreamController<void> _changes;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<List<AppEntry>> loadApps() {
    loadCount++;
    if (holdLoads) {
      final completer = Completer<List<AppEntry>>();
      _heldLoads.add(completer);
      return completer.future;
    }
    if (failLoads) {
      return Future<List<AppEntry>>.error(loadError);
    }
    return Future<List<AppEntry>>.value(List<AppEntry>.of(_apps));
  }

  @override
  Future<bool> launchApp(AppEntry app) {
    launchedApps.add(app);
    final error = launchError;
    if (error != null) {
      return Future<bool>.error(error);
    }
    return Future<bool>.value(launchResult);
  }

  @override
  Future<bool> openSettings() {
    openSettingsCount++;
    if (holdSettings) {
      final completer = Completer<bool>();
      _heldSettings.add(completer);
      return completer.future;
    }
    final error = settingsError;
    if (error != null) {
      return Future<bool>.error(error);
    }
    return Future<bool>.value(settingsResult);
  }

  int get pendingSettingsCount => _heldSettings.length;

  void completeNextSettings([bool? result]) {
    final completer = _heldSettings.removeAt(0);
    completer.complete(result ?? settingsResult);
  }

  void failNextSettings([Object? error]) {
    final completer = _heldSettings.removeAt(0);
    completer.completeError(error ?? settingsError ?? StateError('failed'));
  }

  void setApps(List<AppEntry> apps) {
    _apps = List<AppEntry>.of(apps);
  }

  int get pendingLoadCount => _heldLoads.length;

  void completeNextLoad() {
    final completer = _heldLoads.removeAt(0);
    completer.complete(List<AppEntry>.of(_apps));
  }

  void failNextLoad([Object? error]) {
    final completer = _heldLoads.removeAt(0);
    completer.completeError(error ?? loadError);
  }

  void emitChange() {
    _changes.add(null);
  }

  Future<void> close() => _changes.close();
}

class FakeHomePressSource implements HomePressSource {
  FakeHomePressSource() {
    _controller = StreamController<void>.broadcast(
      sync: true,
      onListen: () {
        listenCount++;
        activeListeners++;
      },
      onCancel: () {
        cancelCount++;
        activeListeners--;
      },
    );
  }

  late final StreamController<void> _controller;

  int listenCount = 0;
  int cancelCount = 0;
  int activeListeners = 0;

  @override
  Stream<void> get presses => _controller.stream;

  void pressHome() {
    _controller.add(null);
  }

  Future<void> close() => _controller.close();
}

class FakeFontLicenceSource implements FontLicenceSource {
  FakeFontLicenceSource({
    this.licence = 'SIL OPEN FONT LICENSE Version 1.1',
    this.error,
    this.hold = false,
  });

  String licence;
  Object? error;
  bool hold;
  int loadCount = 0;
  final List<Completer<String>> _heldLoads = [];

  @override
  Future<String> load() {
    loadCount++;
    if (hold) {
      final completer = Completer<String>();
      _heldLoads.add(completer);
      return completer.future;
    }
    final loadError = error;
    if (loadError != null) {
      return Future<String>.error(loadError);
    }
    return Future<String>.value(licence);
  }

  int get pendingLoadCount => _heldLoads.length;

  void completeNextLoad() {
    final completer = _heldLoads.removeAt(0);
    completer.complete(licence);
  }

  void failNextLoad([Object? loadError]) {
    final completer = _heldLoads.removeAt(0);
    completer.completeError(loadError ?? error ?? StateError('licence failed'));
  }
}
