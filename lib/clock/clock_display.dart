import 'package:material_ui/material_ui.dart';

import '../theme/lcd_theme.dart';
import 'clock_format.dart';

class ClockDisplay extends StatelessWidget {
  const ClockDisplay({
    super.key,
    required this.now,
    required this.use24HourFormat,
    required this.batteryLevel,
  });

  final DateTime now;
  final bool use24HourFormat;
  final int? batteryLevel;

  static const Key timeKey = Key('lcd-time');
  static const Key dateKey = Key('lcd-date');
  static const Key batteryKey = Key('lcd-battery');
  static const Key batteryGaugeKey = Key('lcd-battery-gauge');

  @override
  Widget build(BuildContext context) {
    final time = formatClockTime(now, use24HourFormat: use24HourFormat);
    final date = formatClockDate(now);
    final batteryLabel = batteryLevel == null ? '--%' : '$batteryLevel%';
    final batterySemantics = batteryLevel == null
        ? 'Battery level unavailable'
        : 'Battery level $batteryLevel percent';

    final colors = LcdTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ScaledLine(
          child: Text(
            time,
            key: timeKey,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: LcdTypography.clockTime.copyWith(color: colors.ink),
          ),
        ),
        const SizedBox(height: 14),
        _ScaledLine(
          child: Text(
            date,
            key: dateKey,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: LcdTheme.style(context, LcdTypography.clockDate),
          ),
        ),
        const SizedBox(height: 26),
        Semantics(
          label: batterySemantics,
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(
                  key: batteryGaugeKey,
                  size: _BatteryGaugePainter.size,
                  painter: _BatteryGaugePainter(
                    level: batteryLevel,
                    ink: colors.ink,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  batteryLabel,
                  key: batteryKey,
                  maxLines: 1,
                  style: LcdTheme.style(context, LcdTypography.battery),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ScaledLine extends StatelessWidget {
  const _ScaledLine({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FittedBox(fit: BoxFit.scaleDown, child: child);
  }
}

class _BatteryGaugePainter extends CustomPainter {
  const _BatteryGaugePainter({required this.level, required this.ink});

  static const Size size = Size(46, 24);
  static const int _segmentCount = 8;

  final int? level;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = this.ink
      ..isAntiAlias = false;

    // Squared battery body with a terminal nub on the right.
    canvas.drawRect(const Rect.fromLTWH(0, 1, 42, 2), ink);
    canvas.drawRect(const Rect.fromLTWH(0, 21, 42, 2), ink);
    canvas.drawRect(const Rect.fromLTWH(0, 1, 2, 22), ink);
    canvas.drawRect(const Rect.fromLTWH(40, 1, 2, 22), ink);
    canvas.drawRect(const Rect.fromLTWH(42, 8, 4, 8), ink);

    final reading = level;
    if (reading == null) {
      return;
    }

    final clamped = reading < 0 ? 0 : (reading > 100 ? 100 : reading);
    final filledSegments = (clamped * _segmentCount / 100).ceil();
    for (var index = 0; index < filledSegments; index++) {
      canvas.drawRect(Rect.fromLTWH(5 + index * 4, 7, 3, 10), ink);
    }
  }

  @override
  bool shouldRepaint(_BatteryGaugePainter oldDelegate) {
    return oldDelegate.level != level || oldDelegate.ink != ink;
  }
}
