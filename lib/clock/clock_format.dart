const List<String> _weekdayNames = [
  'MON',
  'TUE',
  'WED',
  'THU',
  'FRI',
  'SAT',
  'SUN',
];

const List<String> _monthNames = [
  'JAN',
  'FEB',
  'MAR',
  'APR',
  'MAY',
  'JUN',
  'JUL',
  'AUG',
  'SEP',
  'OCT',
  'NOV',
  'DEC',
];

String formatClockTime(DateTime time, {required bool use24HourFormat}) {
  if (use24HourFormat) {
    return '${_twoDigits(time.hour)}:${_twoDigits(time.minute)}';
  }

  final hour = time.hour % 12;
  final displayHour = hour == 0 ? 12 : hour;
  final period = time.hour < 12 ? 'AM' : 'PM';
  return '$displayHour:${_twoDigits(time.minute)} $period';
}

String formatClockDate(DateTime time) {
  final weekday = _weekdayNames[time.weekday - 1];
  final month = _monthNames[time.month - 1];
  return '$weekday ${time.day} $month ${time.year}';
}

Duration durationUntilNextMinute(DateTime now) {
  final startOfMinute = DateTime(
    now.year,
    now.month,
    now.day,
    now.hour,
    now.minute,
  );
  final nextMinute = startOfMinute.add(const Duration(minutes: 1));
  return nextMinute.difference(now);
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');
