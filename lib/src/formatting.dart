const List<String> _weekdays = <String>[
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

const List<String> _months = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _two(int value) => value.toString().padLeft(2, '0');

/// `Sat 6 Dec, 00:00`
String formatDateTime(DateTime value) {
  final weekday = _weekdays[value.weekday - 1];
  final month = _months[value.month - 1];
  return '$weekday ${value.day} $month, ${_two(value.hour)}:${_two(value.minute)}';
}

/// Short relative distance used for the "next change" line, e.g. `4h 20m`.
String formatCountdown(DateTime target, {DateTime? now}) {
  final remaining = target.difference(now ?? DateTime.now());
  if (remaining.isNegative) {
    return 'any moment now';
  }
  final days = remaining.inDays;
  final hours = remaining.inHours % 24;
  final minutes = remaining.inMinutes % 60;
  if (days > 0) {
    return '${days}d ${hours}h';
  }
  if (hours > 0) {
    return '${hours}h ${minutes}m';
  }
  return '${minutes}m';
}
