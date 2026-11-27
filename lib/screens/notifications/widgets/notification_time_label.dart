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

/// Short relative time for a list row: "Just now", "5m", "3h", "Yesterday", "Mon", "26 Nov".
String formatRelativeTime(DateTime createdAt, DateTime now) {
  final local = createdAt.toLocal();
  final elapsed = now.difference(local);
  final days = _countCalendarDaysBetween(local, now);
  if (elapsed.inMinutes < 1) return 'Just now';
  if (days <= 0 && elapsed.inHours < 1) return '${elapsed.inMinutes}m';
  if (days <= 0) return '${elapsed.inHours}h';
  if (days == 1) return 'Yesterday';
  if (days < 7) return DateFormat.E().format(local);
  if (local.year == now.year) return DateFormat('d MMM').format(local);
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
