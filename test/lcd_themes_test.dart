import 'package:flutter_test/flutter_test.dart';
import 'package:retro_phone/theme/lcd_themes.dart';

void main() {
  test('all five themes reach at least 7:1 contrast', () {
    expect(LcdThemeSpec.all, hasLength(5));
    expect(
      LcdThemeSpec.all.map((spec) => spec.id),
      containsAll(LcdThemeId.values),
    );
    for (final spec in LcdThemeSpec.all) {
      final ratio = lcdContrastRatio(spec.glass, spec.ink);
      expect(ratio, greaterThanOrEqualTo(7), reason: '${spec.label}: $ratio');
      // Symmetric: fg/bg order does not matter.
      expect(lcdContrastRatio(spec.ink, spec.glass), closeTo(ratio, 0.001));
    }
  });

  test('text sizes provide three distinct scales', () {
    final scales = LcdTextSize.values.map((size) => size.scale).toSet();
    expect(scales, hasLength(3));
    expect(LcdTextSize.small.scale, lessThan(1));
    expect(LcdTextSize.large.scale, greaterThan(1));
  });
}
