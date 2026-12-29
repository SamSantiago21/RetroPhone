import 'package:material_ui/material_ui.dart';

import '../settings/retro_settings.dart';
import '../widgets/lcd_selectable_row.dart';
import 'app_entry.dart';

enum AppOption { open, toggleHidden, rename }

extension AppOptionDetails on AppOption {
  String get label => switch (this) {
    AppOption.open => 'Open',
    AppOption.toggleHidden => 'Hide',
    AppOption.rename => 'Rename',
  };
}

/// Long-press options for one app in the drawer: open it, hide or
/// unhide it, or rename its display label. First tap highlights,
/// second tap (or Select via the parent) activates.
class AppOptionsScreen extends StatefulWidget {
  const AppOptionsScreen({
    super.key,
    required this.app,
    required this.settings,
    required this.onOpen,
    required this.onToggleHidden,
    required this.onRename,
  });

  final AppEntry app;
  final RetroSettings settings;
  final VoidCallback onOpen;
  final VoidCallback onToggleHidden;
  final VoidCallback onRename;

  static const Key listKey = Key('app-options-list');
  static Key rowKey(AppOption option) =>
      ValueKey<String>('app-option-${option.name}');

  @override
  State<AppOptionsScreen> createState() => _AppOptionsScreenState();
}

class _AppOptionsScreenState extends State<AppOptionsScreen> {
  AppOption? _selected;

  void _onTap(AppOption option) {
    if (_selected == option) {
      _activate(option);
      return;
    }
    setState(() => _selected = option);
  }

  void _activate(AppOption option) {
    switch (option) {
      case AppOption.open:
        widget.onOpen();
      case AppOption.toggleHidden:
        widget.onToggleHidden();
      case AppOption.rename:
        widget.onRename();
    }
  }

  String _labelFor(AppOption option) {
    final settings = widget.settings;
    return switch (option) {
      AppOption.open => 'Open',
      AppOption.toggleHidden =>
        settings.isHidden(widget.app.id) ? 'Unhide' : 'Hide',
      AppOption.rename => 'Rename',
    };
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.settings,
      builder: (context, _) {
        return ListView(
          key: AppOptionsScreen.listKey,
          padding: EdgeInsets.zero,
          children: [
            for (final option in AppOption.values)
              LcdSelectableRow(
                key: AppOptionsScreen.rowKey(option),
                leading: '${option.index + 1}',
                label: _labelFor(option),
                selected: _selected == option,
                onTap: () => _onTap(option),
              ),
          ],
        );
      },
    );
  }
}
