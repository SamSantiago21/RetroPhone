import 'package:flutter/services.dart';

abstract final class AppInfo {
  static const String name = 'RetroPhone';
  static const String version = '1.0.0';
  static const String fontLicenceAsset = 'assets/fonts/OFL.txt';
}

abstract interface class FontLicenceSource {
  Future<String> load();
}

final class AssetFontLicenceSource implements FontLicenceSource {
  const AssetFontLicenceSource();

  @override
  Future<String> load() => rootBundle.loadString(AppInfo.fontLicenceAsset);
}
