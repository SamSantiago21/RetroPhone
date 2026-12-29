import 'package:material_ui/material_ui.dart';

import '../theme/lcd_theme.dart';

/// A hard-edged list row that inverts the two LCD colours when selected.
class LcdSelectableRow extends StatelessWidget {
  const LcdSelectableRow({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
    this.onLongPress,
  });

  final String label;
  final String? leading;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final colors = LcdTheme.of(context);
    final background = selected ? colors.ink : colors.glass;
    final foreground = selected ? colors.glass : colors.ink;
    final base = LcdTheme.style(context, LcdTypography.appList);
    final textStyle = base.copyWith(color: foreground);
    final number = leading;
    final semanticLabel = number == null ? label : '$number $label';

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: semanticLabel,
      onTap: onTap,
      onLongPress: onLongPress,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: background,
            border: Border(bottom: BorderSide(color: colors.ink, width: 1)),
          ),
          child: Row(
            children: [
              if (number != null) ...[
                SizedBox(
                  width: 28,
                  child: Text(number, maxLines: 1, style: textStyle),
                ),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
