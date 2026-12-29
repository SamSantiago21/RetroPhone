import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:retro_phone/theme/lcd_theme.dart';
import 'package:retro_phone/widgets/lcd_selectable_row.dart';

const _rowKey = ValueKey<String>('test-row');

Future<void> _pumpRow(
  WidgetTester tester, {
  String label = 'Apps',
  String? leading = '1',
  bool selected = false,
  VoidCallback? onTap,
  double? width,
}) async {
  final row = LcdSelectableRow(
    key: _rowKey,
    label: label,
    leading: leading,
    selected: selected,
    onTap: onTap ?? () {},
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: buildLcdTheme(),
      home: Scaffold(
        body: width == null
            ? row
            : Center(
                child: SizedBox(width: width, child: row),
              ),
      ),
    ),
  );
}

Container _container(WidgetTester tester) => tester.widget<Container>(
  find
      .descendant(of: find.byKey(_rowKey), matching: find.byType(Container))
      .first,
);

void main() {
  testWidgets(
    'exposes button and selected semantics and handles the semantic tap action',
    (tester) async {
      var taps = 0;
      final semantics = tester.ensureSemantics();

      await _pumpRow(tester, onTap: () => taps++);
      final row = find.byKey(_rowKey);

      expect(
        tester.getSemantics(row),
        isSemantics(
          label: '1 Apps',
          isButton: true,
          hasSelectedState: true,
          isSelected: false,
          hasTapAction: true,
        ),
      );

      tester.semantics.tap(find.semantics.byLabel('1 Apps'));
      await tester.pump();
      expect(taps, 1);

      await _pumpRow(tester, selected: true, onTap: () => taps++);
      expect(
        tester.getSemantics(row),
        isSemantics(
          label: '1 Apps',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );

      tester.semantics.tap(find.semantics.byLabel('1 Apps'));
      await tester.pump();
      expect(taps, 2);

      semantics.dispose();
    },
  );

  testWidgets(
    'inverts the LCD colours when selected without ink or animations',
    (tester) async {
      var taps = 0;
      await _pumpRow(tester, onTap: () => taps++);
      final row = find.byKey(_rowKey);

      expect(_container(tester).decoration, isA<BoxDecoration>());
      expect(
        (_container(tester).decoration! as BoxDecoration).color,
        LcdPalette.glass,
      );
      expect(
        tester.widget<Text>(find.text('Apps')).style?.color,
        LcdPalette.ink,
      );
      expect(tester.widget<Text>(find.text('1')).style?.color, LcdPalette.ink);
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
      expect(
        find.descendant(of: row, matching: find.byType(InkWell)),
        findsNothing,
      );
      expect(
        find.descendant(of: row, matching: find.byType(InkResponse)),
        findsNothing,
      );
      expect(
        find.descendant(of: row, matching: find.byType(AnimatedContainer)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: row,
          matching: find.byType(AnimatedDefaultTextStyle),
        ),
        findsNothing,
      );

      await tester.tap(row);
      expect(taps, 1);

      await _pumpRow(tester, selected: true, onTap: () => taps++);

      expect(
        (_container(tester).decoration! as BoxDecoration).color,
        LcdPalette.ink,
      );
      expect(
        tester.widget<Text>(find.text('Apps')).style?.color,
        LcdPalette.glass,
      );
      expect(
        tester.widget<Text>(find.text('1')).style?.color,
        LcdPalette.glass,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('uses the label alone as semantics when there is no number', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await _pumpRow(tester, label: 'Calendar', leading: null);

    expect(
      tester.getSemantics(find.byKey(_rowKey)),
      isSemantics(
        label: 'Calendar',
        isButton: true,
        hasSelectedState: true,
        isSelected: false,
        hasTapAction: true,
      ),
    );

    semantics.dispose();
  });

  testWidgets('long labels are single-line and ellipsized without overflow', (
    tester,
  ) async {
    const longLabel =
        'Supercalifragilisticexpialidocious Application With A Very Long Name 1234567890';
    await _pumpRow(tester, label: longLabel, width: 150);

    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.text(longLabel));
    expect(text.maxLines, 1);
    expect(text.softWrap, isFalse);
    expect(text.overflow, TextOverflow.ellipsis);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.text(longLabel),
    );
    expect(paragraph.didExceedMaxLines, isTrue);
    expect(tester.getSize(find.byKey(_rowKey)).width, 150);
    expect(paragraph.size.width, lessThan(150));

    await _pumpRow(tester, label: longLabel, selected: true, width: 150);

    expect(tester.takeException(), isNull);
    expect(
      tester
          .renderObject<RenderParagraph>(find.text(longLabel))
          .didExceedMaxLines,
      isTrue,
    );
    expect(
      tester.widget<Text>(find.text(longLabel)).style?.color,
      LcdPalette.glass,
    );
  });
}
