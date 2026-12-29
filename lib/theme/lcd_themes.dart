import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// User preference for light vs dark LCD palettes.
enum LcdThemeMode { auto, light, dark }

extension LcdThemeModeDetails on LcdThemeMode {
  String get label => switch (this) {
    LcdThemeMode.auto => 'Auto',
    LcdThemeMode.light => 'Light',
    LcdThemeMode.dark => 'Dark',
  };
}

/// The five two-colour LCD themes. Each theme defines both a light and a
/// dark (`glass`, `ink`) pair; every pair must keep strong contrast (>= 4.5:1,
/// targeted >= 7:1).
enum LcdThemeId { moss, ember, slate, chalk, night }

final class LcdThemeSpec {
  const LcdThemeSpec({
    required this.id,
    required this.label,
    required this.glass,
    required this.ink,
    required this.darkGlass,
    required this.darkInk,
  });

  final LcdThemeId id;
  final String label;
  final Color glass;
  final Color ink;
  final Color darkGlass;
  final Color darkInk;

  ({Color glass, Color ink}) paletteFor(Brightness brightness) {
    return brightness == Brightness.dark
        ? (glass: darkGlass, ink: darkInk)
        : (glass: glass, ink: ink);
  }

  static const List<LcdThemeSpec> all = [
    LcdThemeSpec(
      id: LcdThemeId.moss,
      label: 'Moss',
      glass: Color(0xFFB4C39A),
      ink: Color(0xFF1C2A18),
      darkGlass: Color(0xFF182216),
      darkInk: Color(0xFFC5D4AA),
    ),
    LcdThemeSpec(
      id: LcdThemeId.ember,
      label: 'Ember',
      glass: Color(0xFFF0C8A0),
      ink: Color(0xFF2E1508),
      darkGlass: Color(0xFF21140E),
      darkInk: Color(0xFFF0C8A0),
    ),
    LcdThemeSpec(
      id: LcdThemeId.slate,
      label: 'Slate',
      glass: Color(0xFFC2CED8),
      ink: Color(0xFF16202A),
      darkGlass: Color(0xFF141B22),
      darkInk: Color(0xFFC8D6E2),
    ),
    LcdThemeSpec(
      id: LcdThemeId.chalk,
      label: 'Chalk',
      glass: Color(0xFFF5F1E4),
      ink: Color(0xFF191919),
      darkGlass: Color(0xFF191917),
      darkInk: Color(0xFFECE6D8),
    ),
    LcdThemeSpec(
      id: LcdThemeId.night,
      label: 'Night',
      glass: Color(0xFFDCE2E8),
      ink: Color(0xFF12181F),
      darkGlass: Color(0xFF12181F),
      darkInk: Color(0xFFEDE6D6),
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
