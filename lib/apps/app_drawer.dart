import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../home/soft_key_bar.dart';
import '../settings/retro_settings.dart';
import '../theme/lcd_theme.dart';
import '../widgets/lcd_selectable_row.dart';
import 'app_catalog.dart';
import 'app_entry.dart';

class AppDrawer extends StatefulWidget {
  const AppDrawer({
    super.key,
    required this.catalog,
    required this.onBack,
    required this.onLaunchSucceeded,
    this.shouldPauseApp,
    this.onPauseRequested,
    this.settings,
    this.onOptionsRequested,
  });

  final AppCatalog catalog;
  final VoidCallback onBack;
  final VoidCallback onLaunchSucceeded;

  /// Optional pause gate (milestone 6). When [shouldPauseApp] returns
  /// true for an app, [onPauseRequested] runs instead of launching.
  final bool Function(AppEntry app)? shouldPauseApp;
  final ValueChanged<AppEntry>? onPauseRequested;

  /// Optional app management (milestone 7): hidden/renamed labels and
  /// long-press options. Null keeps the plain drawer behaviour.
  final RetroSettings? settings;
  final ValueChanged<AppEntry>? onOptionsRequested;

  static const Key searchKey = Key('app-search');
  static const Key listKey = Key('app-list');
  static const Key loadingKey = Key('app-loading');
  static const Key emptyKey = Key('app-empty');
  static const Key errorKey = Key('app-error');

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  final TextEditingController _searchController = TextEditingController();
  StreamSubscription<void>? _changesSubscription;
  List<AppEntry> _apps = const [];
  String _query = '';
  String? _selectedId;
  bool _initialLoadComplete = false;
  bool _initialLoadFailed = false;
  bool _refreshing = false;
  bool _refreshQueued = false;
  bool _launching = false;

  @override
  void initState() {
    super.initState();
    _changesSubscription = widget.catalog.changes.listen(
      (_) => _refresh(),
      onError: (Object error, StackTrace stackTrace) {},
    );
    unawaited(_refresh());
  }

  @override
  void dispose() {
    _changesSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Apps shown for the current query. With settings attached, hidden
  /// apps are excluded for an empty query but found (and labelled) by
  /// search; search matches both the renamed and the original label.
  List<AppEntry> _visibleApps(List<AppEntry> apps, String query) {
    final settings = widget.settings;
    final normalized = query.trim().toLowerCase();
    return List.unmodifiable(
      apps.where((app) {
        if (settings != null &&
            normalized.isEmpty &&
            settings.isHidden(app.id)) {
          return false;
        }
        if (normalized.isEmpty) return true;
        final label = settings?.displayLabel(app) ?? app.label;
        return label.toLowerCase().contains(normalized) ||
            app.label.toLowerCase().contains(normalized);
      }),
    );
  }

  String _rowLabel(AppEntry app) {
    final settings = widget.settings;
    final label = settings?.displayLabel(app) ?? app.label;
    final hidden = settings?.isHidden(app.id) ?? false;
    return hidden && _query.trim().isNotEmpty ? '$label (HIDDEN)' : label;
  }

  List<AppEntry> _sortLoaded(List<AppEntry> apps) {
    final sorted = sortAppEntries(apps);
    final settings = widget.settings;
    if (settings == null) return sorted;
    final copy = [...sorted];
    copy.sort((a, b) {
      final byLabel = settings
          .displayLabel(a)
          .toLowerCase()
          .compareTo(settings.displayLabel(b).toLowerCase());
      if (byLabel != 0) return byLabel;
      return sortAppEntries([a, b]).first == a ? -1 : 1;
    });
    return List.unmodifiable(copy);
  }

  void _onQueryChanged(String value) {
    setState(() {
      _query = value;
      final selectedId = _selectedId;
      if (selectedId != null &&
          !_visibleApps(_apps, value).any((app) => app.id == selectedId)) {
        _selectedId = null;
      }
    });
  }

  Future<void> _refresh() async {
    if (_refreshing) {
      _refreshQueued = true;
      return;
    }
    _refreshing = true;
    try {
      final apps = _sortLoaded(await widget.catalog.loadApps());
      if (!mounted) {
        return;
      }
      setState(() {
        _apps = apps;
        final selectedId = _selectedId;
        if (selectedId != null &&
            !_visibleApps(apps, _query).any((app) => app.id == selectedId)) {
          _selectedId = null;
        }
        _initialLoadComplete = true;
        _initialLoadFailed = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        if (!_initialLoadComplete) {
          _initialLoadFailed = true;
        }
      });
    } finally {
      _refreshing = false;
      if (mounted && _refreshQueued) {
        _refreshQueued = false;
        unawaited(_refresh());
      } else if (!mounted) {
        _refreshQueued = false;
      }
    }
  }

  AppEntry? _selectedApp() {
    final selectedId = _selectedId;
    if (selectedId == null) {
      return null;
    }
    for (final app in _visibleApps(_apps, _query)) {
      if (app.id == selectedId) {
        return app;
      }
    }
    return null;
  }

  void _onRowTap(AppEntry app) {
    if (_launching) {
      return;
    }
    if (_selectedId == app.id) {
      unawaited(_launch(app));
      return;
    }
    setState(() => _selectedId = app.id);
  }

  void _activateSelected() {
    if (_launching) {
      return;
    }
    final app = _selectedApp();
    if (app != null) {
      unawaited(_launch(app));
    }
  }

  Future<void> _launch(AppEntry app) async {
    if (_launching) {
      return;
    }
    final shouldPause = widget.shouldPauseApp;
    final onPauseRequested = widget.onPauseRequested;
    if (shouldPause != null && onPauseRequested != null && shouldPause(app)) {
      FocusManager.instance.primaryFocus?.unfocus();
      onPauseRequested(app);
      return;
    }
    _launching = true;
    FocusManager.instance.primaryFocus?.unfocus();

    var launched = false;
    try {
      launched = await widget.catalog.launchApp(app);
    } catch (_) {
      launched = false;
    }

    _launching = false;
    if (!mounted) {
      return;
    }
    if (launched) {
      widget.onLaunchSucceeded();
    } else {
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = LcdTheme.of(context);
    final filteredApps = _visibleApps(_apps, _query);

    return Column(
      children: [
        Expanded(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  key: AppDrawer.searchKey,
                  controller: _searchController,
                  onChanged: _onQueryChanged,
                  style: LcdTheme.style(context, LcdTypography.search),
                  cursorColor: colors.ink,
                  cursorWidth: 2,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'SEARCH',
                    hintStyle: LcdTheme.style(context, LcdTypography.search),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: UnderlineInputBorder(
                      borderSide: BorderSide(color: colors.ink, width: 2),
                      borderRadius: BorderRadius.zero,
                    ),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: colors.ink, width: 2),
                      borderRadius: BorderRadius.zero,
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: colors.ink, width: 2),
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                ),
              ),
              Expanded(child: _buildBody(filteredApps)),
            ],
          ),
        ),
        SoftKeyBar(
          leftLabel: 'Select',
          onLeftPressed: _activateSelected,
          rightLabel: 'Back',
          onRightPressed: widget.onBack,
        ),
      ],
    );
  }

  Widget _buildBody(List<AppEntry> apps) {
    if (!_initialLoadComplete) {
      if (_initialLoadFailed) {
        return Center(
          child: Text(
            'APPS UNAVAILABLE',
            key: AppDrawer.errorKey,
            textAlign: TextAlign.center,
            style: LcdTheme.style(context, LcdTypography.message),
          ),
        );
      }
      return Center(
        child: Text(
          'LOADING',
          key: AppDrawer.loadingKey,
          textAlign: TextAlign.center,
          style: LcdTheme.style(context, LcdTypography.message),
        ),
      );
    }

    if (apps.isEmpty) {
      return Center(
        child: Text(
          'NO APPS FOUND',
          key: AppDrawer.emptyKey,
          textAlign: TextAlign.center,
          style: LcdTheme.style(context, LcdTypography.message),
        ),
      );
    }

    return ListView.builder(
      key: AppDrawer.listKey,
      padding: EdgeInsets.zero,
      itemCount: apps.length,
      itemBuilder: (context, index) {
        final app = apps[index];
        return LcdSelectableRow(
          key: ValueKey<String>('app-row-${app.id}'),
          label: _rowLabel(app),
          selected: app.id == _selectedId,
          onTap: () => _onRowTap(app),
          onLongPress: widget.onOptionsRequested == null
              ? null
              : () => widget.onOptionsRequested!(app),
        );
      },
    );
  }
}
