import 'package:material_ui/material_ui.dart';

import '../theme/lcd_themes.dart';
import '../widgets/lcd_selectable_row.dart';
import 'retro_settings.dart';

enum SettingsRow { essentials, theme, textSize, layout, pause, pauseWait }

extension SettingsRowDetails on SettingsRow {
  String get label => switch (this) {
    SettingsRow.essentials => 'Essentials',
    SettingsRow.theme => 'Theme',
    SettingsRow.textSize => 'Text size',
    SettingsRow.layout => 'Layout',
    SettingsRow.pause => 'Pause',
    SettingsRow.pauseWait => 'Pause wait',
  };
}

/// RetroPhone's own settings. Tapping a row cycles its value (theme,
/// text size, layout) or opens the essentials picker. The parent screen
/// supplies the softkey bar.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.onEssentialsTap,
  });

  final RetroSettings settings;
  final VoidCallback onEssentialsTap;

  static const Key listKey = Key('settings-list');
  static Key rowKey(SettingsRow row) =>
      ValueKey<String>('settings-row-${row.name}');

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  SettingsRow? _selected;

  void _onTap(SettingsRow row) {
    if (_selected == row) {
      _activate(row);
      return;
    }
    setState(() => _selected = row);
  }

  void _activate(SettingsRow row) {
    switch (row) {
      case SettingsRow.essentials:
        widget.onEssentialsTap();
      case SettingsRow.theme:
        widget.settings.cycleTheme();
      case SettingsRow.textSize:
        widget.settings.cycleTextSize();
      case SettingsRow.layout:
        widget.settings.cycleLayout();
      case SettingsRow.pause:
        final settings = widget.settings;
        settings.update(() => settings.pauseEnabled = !settings.pauseEnabled);
      case SettingsRow.pauseWait:
        final settings = widget.settings;
        settings.update(
          () => settings.pauseWaitEnabled = !settings.pauseWaitEnabled,
        );
    }
  }

  String _valueLabel(SettingsRow row) {
    final settings = widget.settings;
    return switch (row) {
      SettingsRow.essentials => '${settings.essentialIds.length}/6',
      SettingsRow.theme => LcdThemeSpec.of(settings.themeId).label,
      SettingsRow.textSize => settings.textSize.label,
      SettingsRow.layout => settings.layout.label,
      SettingsRow.pause => settings.pauseEnabled ? 'On' : 'Off',
      SettingsRow.pauseWait => settings.pauseWaitEnabled ? 'On' : 'Off',
    };
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.settings,
      builder: (context, _) {
        return ListView(
          key: SettingsScreen.listKey,
          padding: EdgeInsets.zero,
          children: [
            for (final row in SettingsRow.values)
              LcdSelectableRow(
                key: SettingsScreen.rowKey(row),
                leading: '${row.index + 1}',
                label: '${row.label}: ${_valueLabel(row)}',
                selected: _selected == row,
                onTap: () => _onTap(row),
              ),
          ],
        );
      },
    );
  }
}
