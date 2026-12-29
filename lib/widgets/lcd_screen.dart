import 'package:material_ui/material_ui.dart';

import '../home/soft_key_bar.dart';
import '../theme/lcd_theme.dart';

/// The standard RetroPhone screen: status strip (time, battery), a
/// title bar underlined by a 2px rule, content, and a softkey bar
/// (left action, right Back). Square corners, no motion.
class LcdScreen extends StatelessWidget {
  const LcdScreen({
    super.key,
    required this.title,
    required this.statusTime,
    required this.batteryLevel,
    required this.child,
    this.leftLabel,
    this.onLeftPressed,
    this.rightLabel,
    this.onRightPressed,
    this.showSoftKeys = true,
    this.onStatusTap,
  });

  final String title;
  final String statusTime;
  final int? batteryLevel;
  final Widget child;
  final String? leftLabel;
  final VoidCallback? onLeftPressed;
  final String? rightLabel;
  final VoidCallback? onRightPressed;
  final bool showSoftKeys;
  final VoidCallback? onStatusTap;

  static const Key statusKey = Key('lcd-status-strip');
  static const Key titleKey = Key('lcd-title-bar');

  @override
  Widget build(BuildContext context) {
    final colors = LcdTheme.of(context);
    final batteryLabel = batteryLevel == null ? '--%' : '$batteryLevel%';
    final statusStrip = Container(
      key: statusKey,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.ink, width: 2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            statusTime,
            maxLines: 1,
            style: LcdTheme.style(context, LcdTypography.statusStrip),
          ),
          Text(
            batteryLabel,
            maxLines: 1,
            style: LcdTheme.style(context, LcdTypography.statusStrip),
          ),
        ],
      ),
    );
    return Column(
      children: [
        if (onStatusTap != null)
          Semantics(
            button: true,
            label: 'Notifications',
            onTap: onStatusTap,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onStatusTap,
              child: statusStrip,
            ),
          )
        else
          statusStrip,
        Container(
          key: titleKey,
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.ink, width: 2)),
          ),
          child: Text(
            title,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: LcdTheme.style(context, LcdTypography.menuTitle),
          ),
        ),
        Expanded(child: child),
        if (showSoftKeys)
          SoftKeyBar(
            leftLabel: leftLabel,
            onLeftPressed: onLeftPressed,
            rightLabel: rightLabel,
            onRightPressed: onRightPressed,
          ),
      ],
    );
  }
}
