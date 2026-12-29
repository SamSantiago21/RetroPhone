import 'package:material_ui/material_ui.dart';

import '../theme/lcd_theme.dart';

/// Our own hard-edged T9-style keypad: digits 0-9 plus Clear and
/// Delete. Square keys, no ripples, every target at least 48dp.
class T9Keypad extends StatelessWidget {
  const T9Keypad({super.key, required this.onKey, this.enabled = true});

  final ValueChanged<String> onKey;
  final bool enabled;

  static const Key keypadKey = Key('t9-keypad');
  static Key digitKey(String digit) => ValueKey<String>('t9-key-$digit');
  static const Key clearKey = Key('t9-key-clear');
  static const Key deleteKey = Key('t9-key-delete');

  static const List<List<String>> _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['C', '0', 'D'],
  ];

  @override
  Widget build(BuildContext context) {
    final colors = LcdTheme.of(context);
    return GridView.builder(
      key: keypadKey,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisExtent: 56,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: 12,
      itemBuilder: (context, index) {
        final key = _rows[index ~/ 3][index % 3];
        final isDigit = key != 'C' && key != 'D';
        final label = key == 'C'
            ? 'CLR'
            : key == 'D'
            ? 'DEL'
            : key;
        final semanticLabel = key == 'C'
            ? 'Clear'
            : key == 'D'
            ? 'Delete'
            : 'Digit $key';
        return Semantics(
          container: true,
          button: true,
          enabled: enabled,
          label: semanticLabel,
          onTap: enabled ? () => onKey(key) : null,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? () => onKey(key) : null,
            child: Container(
              key: isDigit
                  ? digitKey(key)
                  : key == 'C'
                  ? clearKey
                  : deleteKey,
              decoration: BoxDecoration(
                border: Border.all(color: colors.ink, width: 2),
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                maxLines: 1,
                style: LcdTheme.style(context, LcdTypography.appList),
              ),
            ),
          ),
        );
      },
    );
  }
}
