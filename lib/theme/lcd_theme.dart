import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The two colours of the monochrome LCD.
abstract final class LcdPalette {
  static const Color glass = Color(0xFFB4C39A);
  static const Color ink = Color(0xFF1C2A18);
}

abstract final class LcdTypography {
  static const String pixelFontFamily = 'Silkscreen';

  static const TextStyle clockTime = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 44,
    height: 1,
    letterSpacing: 1,
    color: LcdPalette.ink,
  );

  static const TextStyle clockDate = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 15,
    height: 1,
    letterSpacing: 1,
    color: LcdPalette.ink,
  );

  static const TextStyle battery = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 15,
    height: 1,
    letterSpacing: 1,
    color: LcdPalette.ink,
  );

  static const TextStyle softKey = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 13,
    height: 1,
    letterSpacing: 1,
    color: LcdPalette.ink,
  );

  static const TextStyle search = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 14,
    height: 1.2,
    letterSpacing: 1,
    color: LcdPalette.ink,
  );

  static const TextStyle appList = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 15,
    height: 1,
    letterSpacing: 1,
    color: LcdPalette.ink,
  );

  static const TextStyle message = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 14,
    height: 1.2,
    letterSpacing: 1,
    color: LcdPalette.ink,
  );

  static const TextStyle menuTitle = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 15,
    height: 1,
    letterSpacing: 2,
    color: LcdPalette.ink,
  );

  static const TextStyle aboutLabel = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 11,
    height: 1,
    letterSpacing: 1,
    color: LcdPalette.ink,
  );

  static const TextStyle aboutHeading = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 14,
    height: 1.2,
    letterSpacing: 1,
    color: LcdPalette.ink,
  );

  static const TextStyle aboutValue = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 15,
    height: 1.2,
    letterSpacing: 1,
    color: LcdPalette.ink,
  );

  static const TextStyle licence = TextStyle(
    fontFamily: pixelFontFamily,
    fontSize: 12,
    height: 1.5,
    letterSpacing: 0.5,
    color: LcdPalette.ink,
  );
}

abstract final class LcdSystemUi {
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

ThemeData buildLcdTheme() {
  const colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: LcdPalette.ink,
    onPrimary: LcdPalette.glass,
    secondary: LcdPalette.ink,
    onSecondary: LcdPalette.glass,
    error: LcdPalette.ink,
    onError: LcdPalette.glass,
    surface: LcdPalette.glass,
    onSurface: LcdPalette.ink,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: LcdPalette.glass,
    fontFamily: LcdTypography.pixelFontFamily,
    splashFactory: NoSplash.splashFactory,
  );
}
