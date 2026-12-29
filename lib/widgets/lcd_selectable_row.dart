import 'package:material_ui/material_ui.dart';

import '../theme/lcd_theme.dart';

/// A hard-edged list row that inverts the two LCD colours when selected
/// or while pressed (instant snap, no smooth animation).
class LcdSelectableRow extends StatefulWidget {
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
  State<LcdSelectableRow> createState() => _LcdSelectableRowState();
}

class _LcdSelectableRowState extends State<LcdSelectableRow> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = LcdTheme.of(context);
    final inverted = widget.selected || _pressed;
    final background = inverted ? colors.ink : colors.glass;
    final foreground = inverted ? colors.glass : colors.ink;
    final base = LcdTheme.style(context, LcdTypography.appList);
    final textStyle = base.copyWith(color: foreground);
    final number = widget.leading;
    final semanticLabel = number == null
        ? widget.label
        : '$number ${widget.label}';

    return Semantics(
      container: true,
      button: true,
      selected: widget.selected,
      label: semanticLabel,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      excludeSemantics: true,
      child: Listener(
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapCancel: () => _setPressed(false),
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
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
                    widget.label,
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
      ),
    );
  }
}
