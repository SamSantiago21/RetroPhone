import 'package:flutter/services.dart';

import 'pixel_pattern.dart';

/// Sets a generated pattern as the lock-screen wallpaper only.
/// The home-screen wallpaper is never touched.
abstract interface class WallpaperSetter {
  Future<bool> setLockWallpaper(
    PixelPattern pattern, {
    required Color glass,
    required Color ink,
  });
}

final class PlatformWallpaperSetter implements WallpaperSetter {
  const PlatformWallpaperSetter();

  static const MethodChannel _channel = MethodChannel('retro_phone/wallpaper');

  @override
  Future<bool> setLockWallpaper(
    PixelPattern pattern, {
    required Color glass,
    required Color ink,
  }) async {
    final result = await _channel.invokeMethod<bool>('setLockWallpaper', {
      'columns': pattern.columns,
      'rows': pattern.rows,
      'cells': pattern.toRows(),
      'glass': glass.toARGB32(),
      'ink': ink.toARGB32(),
    });
    return result ?? false;
  }
}
