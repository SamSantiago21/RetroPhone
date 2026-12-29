import 'package:material_ui/material_ui.dart';

import '../theme/lcd_themes.dart';
import '../widgets/lcd_selectable_row.dart';
import 'retro_settings.dart';

enum SettingsRow {
  essentials,
  theme,
  mode,
  textSize,
  layout,
  pause,
  pauseWait,
  wallpaper,
  volume,
  notifications,
}

extension SettingsRowDetails on SettingsRow {
  String get label => switch (this) {
    SettingsRow.essentials => 'Essentials',
    SettingsRow.theme => 'Theme',
    SettingsRow.mode => 'Mode',
    SettingsRow.textSize => 'Text size',
    SettingsRow.layout => 'Layout',
    SettingsRow.pause => 'Pause',
    SettingsRow.pauseWait => 'Pause wait',
    SettingsRow.wallpaper => 'Lock wallpaper',
    SettingsRow.volume => 'Volume panel',
    SettingsRow.notifications => 'Notifications',
  };
}

/// RetroPhone's own settings. Single tap activates a row immediately
/// (cycling its value or opening its sub-screen) with a brief pressed
/// highlight. The parent screen supplies the softkey bar.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.onEssentialsTap,
    this.onWallpaperTap,
    this.onVolumeTap,
    this.onNotificationsTap,
  });

  final RetroSettings settings;
  final VoidCallback onEssentialsTap;
  final VoidCallback? onWallpaperTap;
  final VoidCallback? onVolumeTap;
  final VoidCallback? onNotificationsTap;

  static const Key listKey = Key('settings-list');
  static Key rowKey(SettingsRow row) =>
      ValueKey<String>('settings-row-${row.name}');

  void _activate(SettingsRow row) {
    switch (row) {
      case SettingsRow.essentials:
        onEssentialsTap();
      case SettingsRow.theme:
        settings.cycleTheme();
      case SettingsRow.mode:
        settings.cycleThemeMode();
      case SettingsRow.textSize:
        settings.cycleTextSize();
      case SettingsRow.layout:
        settings.cycleLayout();
      case SettingsRow.pause:
        settings.update(() => settings.pauseEnabled = !settings.pauseEnabled);
      case SettingsRow.pauseWait:
        settings.update(
          () => settings.pauseWaitEnabled = !settings.pauseWaitEnabled,
        );
      case SettingsRow.wallpaper:
        onWallpaperTap?.call();
      case SettingsRow.volume:
        onVolumeTap?.call();
      case SettingsRow.notifications:
        onNotificationsTap?.call();
    }
  }

  String _valueLabel(SettingsRow row) {
    return switch (row) {
      SettingsRow.essentials => '${settings.essentialIds.length}',
      SettingsRow.theme => LcdThemeSpec.of(settings.themeId).label,
      SettingsRow.mode => settings.themeMode.label,
      SettingsRow.textSize => settings.textSize.label,
      SettingsRow.layout => settings.layout.label,
      SettingsRow.pause => settings.pauseEnabled ? 'On' : 'Off',
      SettingsRow.pauseWait => settings.pauseWaitEnabled ? 'On' : 'Off',
      SettingsRow.wallpaper => '',
      SettingsRow.volume => '',
      SettingsRow.notifications => '',
    };
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        return ListView(
          key: SettingsScreen.listKey,
          padding: EdgeInsets.zero,
          children: [
            for (final row in SettingsRow.values)
              LcdSelectableRow(
                key: SettingsScreen.rowKey(row),
                leading: '${row.index + 1}',
                label:
                    row == SettingsRow.wallpaper ||
                        row == SettingsRow.volume ||
                        row == SettingsRow.notifications
                    ? row.label
                    : '${row.label}: ${_valueLabel(row)}',
                selected: false,
                onTap: () => _activate(row),
              ),
          ],
        );
      },
    );
  }
}
