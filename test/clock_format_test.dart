import 'package:flutter_test/flutter_test.dart';

import 'package:retro_phone/clock/clock_format.dart';

void main() {
  group('formatClockTime', () {
    test('uses zero-padded 24-hour time', () {
      expect(
        formatClockTime(DateTime(2026, 12, 29, 0, 0), use24HourFormat: true),
        '00:00',
      );
      expect(
        formatClockTime(DateTime(2026, 12, 29, 9, 5), use24HourFormat: true),
        '09:05',
      );
      expect(
        formatClockTime(DateTime(2026, 12, 29, 23, 59), use24HourFormat: true),
        '23:59',
      );
    });

    test('uses 12-hour time with AM and PM', () {
      expect(
        formatClockTime(DateTime(2026, 12, 29, 0, 5), use24HourFormat: false),
        '12:05 AM',
      );
      expect(
        formatClockTime(DateTime(2026, 12, 29, 9, 5), use24HourFormat: false),
        '9:05 AM',
      );
      expect(
        formatClockTime(DateTime(2026, 12, 29, 12, 0), use24HourFormat: false),
        '12:00 PM',
      );
      expect(
        formatClockTime(DateTime(2026, 12, 29, 13, 5), use24HourFormat: false),
        '1:05 PM',
      );
      expect(
        formatClockTime(DateTime(2026, 12, 29, 23, 59), use24HourFormat: false),
        '11:59 PM',
      );
    });
  });

  test('formats the date in uppercase', () {
    expect(formatClockDate(DateTime(2026, 12, 29)), 'TUE 29 DEC 2026');
    expect(formatClockDate(DateTime(2027, 1, 1)), 'FRI 1 JAN 2027');
  });

  group('durationUntilNextMinute', () {
    test('returns a full minute at an exact minute boundary', () {
      expect(
        durationUntilNextMinute(DateTime(2026, 12, 29, 14, 5)),
        const Duration(minutes: 1),
      );
    });

    test('returns the remaining part of the current minute', () {
      expect(
        durationUntilNextMinute(DateTime(2026, 12, 29, 14, 5, 10, 250)),
        const Duration(seconds: 49, milliseconds: 750),
      );
      expect(
        durationUntilNextMinute(DateTime(2026, 12, 29, 23, 59, 59, 999)),
        const Duration(milliseconds: 1),
      );
    });
  });
}
