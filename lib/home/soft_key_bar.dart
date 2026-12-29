import 'package:material_ui/material_ui.dart';

import '../theme/lcd_theme.dart';

class SoftKeyBar extends StatelessWidget {
  const SoftKeyBar({
    super.key,
    this.leftLabel,
    this.onLeftPressed,
    this.rightLabel,
    this.onRightPressed,
  });

  final String? leftLabel;
  final VoidCallback? onLeftPressed;
  final String? rightLabel;
  final VoidCallback? onRightPressed;

  static const Key leftKey = Key('softkey-left');
  static const Key rightKey = Key('softkey-right');

  @override
  Widget build(BuildContext context) {
    final colors = LcdTheme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.ink, width: 2)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 48,
          child: Row(
            children: [
              Expanded(
                child: _SoftKey(
                  key: leftKey,
                  label: leftLabel,
                  onPressed: onLeftPressed,
                  alignment: Alignment.centerLeft,
                ),
              ),
              Expanded(
                child: _SoftKey(
                  key: rightKey,
                  label: rightLabel,
                  onPressed: onRightPressed,
                  alignment: Alignment.centerRight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SoftKey extends StatelessWidget {
  const _SoftKey({
    super.key,
    required this.label,
    required this.onPressed,
    required this.alignment,
  });

  final String? label;
  final VoidCallback? onPressed;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final text = label;
    final onTap = onPressed;
    if (text == null || onTap == null) {
      return const SizedBox.expand();
    }

    return Semantics(
      button: true,
      label: text,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Align(
          alignment: alignment,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text(
              text,
              maxLines: 1,
              style: LcdTheme.style(context, LcdTypography.softKey),
            ),
          ),
        ),
      ),
    );
  }
}
