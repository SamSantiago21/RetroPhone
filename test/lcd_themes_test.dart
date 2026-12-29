import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:retro_phone/theme/lcd_themes.dart';

void main() {
  test('all five themes reach at least 7:1 contrast in light and dark', () {
    expect(LcdThemeSpec.all, hasLength(5));
    expect(
      LcdThemeSpec.all.map((spec) => spec.id),
      containsAll(LcdThemeId.values),
    );
    for (final spec in LcdThemeSpec.all) {
      for (final brightness in Brightness.values) {
        final pair = spec.paletteFor(brightness);
        final ratio = lcdContrastRatio(pair.glass, pair.ink);
        expect(
          ratio,
          greaterThanOrEqualTo(7),
          reason: '${spec.label} (${brightness.name}): $ratio',
        );
        // Symmetric: fg/bg order does not matter.
        expect(lcdContrastRatio(pair.ink, pair.glass), closeTo(ratio, 0.001));
        if (brightness == Brightness.dark) {
          expect(
            pair.glass.computeLuminance(),
            lessThan(0.18),
            reason: '${spec.label} dark glass should be dark',
          );
        } else {
          expect(
            pair.glass.computeLuminance(),
            greaterThanOrEqualTo(0.18),
            reason: '${spec.label} light glass should be light',
          );
        }
      }
    }
  });

  test('text sizes provide three distinct scales', () {
    final scales = LcdTextSize.values.map((size) => size.scale).toSet();
    expect(scales, hasLength(3));
    expect(LcdTextSize.small.scale, lessThan(1));
    expect(LcdTextSize.large.scale, greaterThan(1));
  });
}
