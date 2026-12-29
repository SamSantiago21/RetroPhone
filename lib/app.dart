import 'package:material_ui/material_ui.dart';

import 'about/app_info.dart';
import 'apps/app_catalog.dart';
import 'apps/home_press_source.dart';
import 'battery/battery_source.dart';
import 'clock/clock.dart';
import 'home/home_screen.dart';
import 'theme/lcd_theme.dart';

class RetroPhoneApp extends StatelessWidget {
  const RetroPhoneApp({
    super.key,
    this.clock = const SystemClock(),
    this.batterySource = const EventChannelBatterySource(),
    this.appCatalog = const PlatformAppCatalog(),
    this.homePressSource = const PlatformHomePressSource(),
    this.fontLicenceSource = const AssetFontLicenceSource(),
  });

  final Clock clock;
  final BatterySource batterySource;
  final AppCatalog appCatalog;
  final HomePressSource homePressSource;
  final FontLicenceSource fontLicenceSource;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: buildLcdTheme(),
      home: HomeScreen(
        clock: clock,
        batterySource: batterySource,
        appCatalog: appCatalog,
        homePressSource: homePressSource,
        fontLicenceSource: fontLicenceSource,
      ),
    );
  }
}
