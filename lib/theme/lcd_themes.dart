import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The five two-colour LCD themes. `glass` is the background colour and
/// `ink` is the foreground colour; every pair must reach at least 7:1.
enum LcdThemeId { moss, ember, slate, chalk, night }

final class LcdThemeSpec {
  const LcdThemeSpec({
    required this.id,
    required this.label,
    required this.glass,
    required this.ink,
  });

  final LcdThemeId id;
  final String label;
  final Color glass;
  final Color ink;

  static const List<LcdThemeSpec> all = [
    LcdThemeSpec(
      id: LcdThemeId.moss,
      label: 'Moss',
      glass: Color(0xFFB4C39A),
      ink: Color(0xFF1C2A18),
    ),
    LcdThemeSpec(
      id: LcdThemeId.ember,
      label: 'Ember',
      glass: Color(0xFFF0C8A0),
      ink: Color(0xFF2E1508),
    ),
    LcdThemeSpec(
      id: LcdThemeId.slate,
      label: 'Slate',
      glass: Color(0xFFC2CED8),
      ink: Color(0xFF16202A),
    ),
    LcdThemeSpec(
      id: LcdThemeId.chalk,
      label: 'Chalk',
      glass: Color(0xFFF5F1E4),
      ink: Color(0xFF191919),
    ),
    LcdThemeSpec(
      id: LcdThemeId.night,
      label: 'Night',
      glass: Color(0xFF12181F),
      ink: Color(0xFFEDE6D6),
    ),
  ];

  static LcdThemeSpec of(LcdThemeId id) =>
      all.firstWhere((spec) => spec.id == id);
}

/// WCAG relative-luminance contrast ratio between two colours.
double lcdContrastRatio(Color a, Color b) {
  final first = _luminance(a);
  final second = _luminance(b);
  final lighter = first > second ? first : second;
  final darker = first > second ? second : first;
  return (lighter + 0.05) / (darker + 0.05);
}

double _luminance(Color color) {
  double channel(int value) {
    final c = value / 255;
    return c <= 0.03928
        ? c / 12.92
        : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  final argb = color.toARGB32();
  return 0.2126 * channel((argb >> 16) & 0xFF) +
      0.7152 * channel((argb >> 8) & 0xFF) +
      0.0722 * channel(argb & 0xFF);
}

enum LcdTextSize { small, standard, large }

extension LcdTextSizeDetails on LcdTextSize {
  String get label => switch (this) {
    LcdTextSize.small => 'Small',
    LcdTextSize.standard => 'Standard',
    LcdTextSize.large => 'Large',
  };

  double get scale => switch (this) {
    LcdTextSize.small => 0.88,
    LcdTextSize.standard => 1.0,
    LcdTextSize.large => 1.18,
  };
}

enum LcdLayout { list, grid }

extension LcdLayoutDetails on LcdLayout {
  String get label => switch (this) {
    LcdLayout.list => 'List',
    LcdLayout.grid => 'Grid',
  };
}
