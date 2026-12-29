import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../apps/app_catalog.dart';
import '../apps/app_entry.dart';
import '../theme/lcd_theme.dart';
import '../widgets/lcd_selectable_row.dart';
import 'retro_settings.dart';

/// Picker for the up-to-six essential apps shown on Home. First tap
/// highlights, second tap toggles; order follows choice order.
class EssentialsScreen extends StatefulWidget {
  const EssentialsScreen({
    super.key,
    required this.catalog,
    required this.settings,
  });

  final AppCatalog catalog;
  final RetroSettings settings;

  static const Key listKey = Key('essentials-list');
  static const Key loadingKey = Key('essentials-loading');
  static const Key emptyKey = Key('essentials-empty');

  @override
  State<EssentialsScreen> createState() => _EssentialsScreenState();
}

class _EssentialsScreenState extends State<EssentialsScreen> {
  List<AppEntry> _apps = const [];
  String? _selectedId;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final apps = sortAppEntries(await widget.catalog.loadApps());
      if (!mounted) return;
      setState(() {
        _apps = apps;
        _loaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loaded = true);
    }
  }

  void _onTap(AppEntry app) {
    if (_selectedId == app.id) {
      widget.settings.toggleEssential(app.id);
      return;
    }
    setState(() => _selectedId = app.id);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.settings,
      builder: (context, _) {
        if (!_loaded) {
          return Center(
            child: Text(
              'LOADING',
              key: EssentialsScreen.loadingKey,
              style: LcdTheme.style(context, LcdTypography.message),
            ),
          );
        }
        if (_apps.isEmpty) {
          return Center(
            child: Text(
              'NO APPS FOUND',
              key: EssentialsScreen.emptyKey,
              style: LcdTheme.style(context, LcdTypography.message),
            ),
          );
        }
        return ListView.builder(
          key: EssentialsScreen.listKey,
          padding: EdgeInsets.zero,
          itemCount: _apps.length,
          itemBuilder: (context, index) {
            final app = _apps[index];
            final essential = widget.settings.isEssential(app.id);
            final position = widget.settings.essentialIds.indexOf(app.id);
            return LcdSelectableRow(
              key: ValueKey<String>('essential-row-${app.id}'),
              leading: essential ? '${position + 1}' : '${index + 1}',
              label: essential
                  ? '${widget.settings.displayLabel(app)} *'
                  : widget.settings.displayLabel(app),
              selected: _selectedId == app.id,
              onTap: () => _onTap(app),
            );
          },
        );
      },
    );
  }
}
