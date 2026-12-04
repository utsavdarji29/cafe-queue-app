import 'package:intl/intl.dart';

/// Date sections shown in the notification inbox.
enum NotificationDateSection { today, yesterday, thisWeek, earlier }

/// Returns the heading text for a date section.
String buildSectionTitle(NotificationDateSection section) => switch (section) {
  NotificationDateSection.today => 'Today',
  NotificationDateSection.yesterday => 'Yesterday',
  NotificationDateSection.thisWeek => 'This week',
  NotificationDateSection.earlier => 'Earlier',
};

/// Places a notification time into Today, Yesterday, This week or Earlier.
NotificationDateSection findDateSection(DateTime createdAt, DateTime now) {
  final days = _countCalendarDaysBetween(createdAt.toLocal(), now);
  if (days <= 0) return NotificationDateSection.today;
  if (days == 1) return NotificationDateSection.yesterday;
  if (days < 7) return NotificationDateSection.thisWeek;
  return NotificationDateSection.earlier;
}

/// Time line of a list card, as in the design: "10:42 AM", "Yesterday, 6:30 PM", "Mon, 6:30 PM",
/// "26 Nov, 6:30 PM", or "26 Nov 2025" for an earlier year.
String formatListTime(DateTime createdAt, DateTime now) {
  final local = createdAt.toLocal();
  final time = DateFormat.jm().format(local);
  final days = _countCalendarDaysBetween(local, now);
  if (days <= 0) return time;
  if (days == 1) return 'Yesterday, $time';
  if (days < 7) return '${DateFormat.E().format(local)}, $time';
  if (local.year == now.year) return '${DateFormat('d MMM').format(local)}, $time';
  return DateFormat('d MMM y').format(local);
}

/// Full date and time for the detail sheet, e.g. "Thu, 26 Nov 2026 · 4:05 PM".
String formatFullTime(DateTime createdAt) {
  final local = createdAt.toLocal();
  return '${DateFormat('EEE, d MMM y').format(local)} · ${DateFormat.jm().format(local)}';
}

/// Counts calendar days from [from] to [to], ignoring the time of day.
int _countCalendarDaysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
