import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'lcd_themes.dart';

/// The two colours of the monochrome LCD (Moss, the default theme).
/// Kept as constants for the default theme; widgets should read the
/// active pair via [LcdTheme.of] so other themes take effect.
abstract final class LcdPalette {
  static const Color glass = Color(0xFFB4C39A);
  static const Color ink = Color(0xFF1C2A18);
}

/// Active LCD colours carried through the widget tree.
final class LcdColors extends ThemeExtension<LcdColors> {
  const LcdColors({
    required this.glass,
    required this.ink,
    required this.textScale,
  });

  factory LcdColors.of(
    LcdThemeId id,
    LcdTextSize textSize, {
    Brightness brightness = Brightness.light,
  }) {
    final palette = LcdThemeSpec.of(id).paletteFor(brightness);
    return LcdColors(
      glass: palette.glass,
      ink: palette.ink,
      textScale: textSize.scale,
    );
  }

  final Color glass;
  final Color ink;
  final double textScale;

  static const LcdColors moss = LcdColors(
    glass: LcdPalette.glass,
    ink: LcdPalette.ink,
    textScale: 1,
  );

  @override
  LcdColors copyWith({Color? glass, Color? ink, double? textScale}) {
    return LcdColors(
      glass: glass ?? this.glass,
      ink: ink ?? this.ink,
      textScale: textScale ?? this.textScale,
    );
  }

  @override
  ThemeExtension<LcdColors> lerp(ThemeExtension<LcdColors>? other, double t) {
    // Hard-edged: no smooth colour motion, snap to the target.
    return other is LcdColors ? other : this;
  }
}

/// Lookup helpers for the active LCD theme.
abstract final class LcdTheme {
  static LcdColors of(BuildContext context) {
    return Theme.of(context).extension<LcdColors>() ?? LcdColors.moss;
  }

  /// Returns [style] recoloured to the active ink and scaled for the
  /// active text size.
  static TextStyle style(BuildContext context, TextStyle style) {
    final colors = of(context);
    final size = style.fontSize;
    return style.copyWith(
      color: colors.ink,
      fontSize: size == null ? null : size * colors.textScale,
    );
  }
}

abstract final class LcdTypography {
  static const String pixelFontFamily = 'Silkscreen';

  static const TextStyle clockTime = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 44,
    height: 1,
    letterSpacing: 1,
  );

  static const TextStyle clockDate = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 15,
    height: 1,
    letterSpacing: 1,
  );

  static const TextStyle battery = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 15,
    height: 1,
    letterSpacing: 1,
  );

  static const TextStyle softKey = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 13,
    height: 1,
    letterSpacing: 1,
  );

  static const TextStyle search = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 14,
    height: 1.2,
    letterSpacing: 1,
  );

  static const TextStyle appList = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 15,
    height: 1,
    letterSpacing: 1,
  );

  static const TextStyle message = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 14,
    height: 1.2,
    letterSpacing: 1,
  );

  static const TextStyle menuTitle = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 15,
    height: 1,
    letterSpacing: 2,
  );

  static const TextStyle aboutLabel = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 11,
    height: 1,
    letterSpacing: 1,
  );

  static const TextStyle aboutHeading = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 14,
    height: 1.2,
    letterSpacing: 1,
  );

  static const TextStyle aboutValue = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 15,
    height: 1.2,
    letterSpacing: 1,
  );

  static const TextStyle licence = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 12,
    height: 1.5,
    letterSpacing: 0.5,
  );

  static const TextStyle statusStrip = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 12,
    height: 1,
    letterSpacing: 1,
  );
}

abstract final class LcdSystemUi {
  static SystemUiOverlayStyle overlayStyleFor(LcdColors colors) {
    final isDarkBackground =
        lcdContrastRatio(colors.glass, colors.ink) > 0 &&
        colors.glass.computeLuminance() < 0.18;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDarkBackground
          ? Brightness.light
          : Brightness.dark,
      statusBarBrightness: isDarkBackground
          ? Brightness.dark
          : Brightness.light,
      systemNavigationBarColor: colors.glass,
      systemNavigationBarDividerColor: colors.glass,
      systemNavigationBarIconBrightness: isDarkBackground
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
  }

  static const SystemUiOverlayStyle overlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: LcdPalette.glass,
    systemNavigationBarDividerColor: LcdPalette.glass,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  );
}

ThemeData buildLcdTheme({
  LcdThemeId themeId = LcdThemeId.moss,
  LcdTextSize textSize = LcdTextSize.standard,
  Brightness brightness = Brightness.light,
}) {
  final colors = LcdColors.of(themeId, textSize, brightness: brightness);
  final inkStyle = TextStyle(color: colors.ink);
  final colorScheme = ColorScheme(
    brightness: colors.glass.computeLuminance() < 0.18
        ? Brightness.dark
        : Brightness.light,
    primary: colors.ink,
    onPrimary: colors.glass,
    secondary: colors.ink,
    onSecondary: colors.glass,
    error: colors.ink,
    onError: colors.glass,
    surface: colors.glass,
    onSurface: colors.ink,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: colors.glass,
    fontFamily: LcdTypography.pixelFontFamily,
    splashFactory: NoSplash.splashFactory,
    extensions: [colors],
    textTheme: TextTheme(
      bodyMedium: inkStyle,
      bodyLarge: inkStyle,
      bodySmall: inkStyle,
      titleMedium: inkStyle,
      titleLarge: inkStyle,
    ),
  );
}
