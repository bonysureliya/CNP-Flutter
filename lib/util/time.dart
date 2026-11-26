import 'package:intl/intl.dart';

/// "just now", "5m ago", "3h ago", "Yesterday 14:05", or "12 Nov 14:05".
String relativeTime(DateTime t, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(t);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  final time = DateFormat.Hm().format(t);
  if (diff.inHours < 48) return 'Yesterday $time';
  return '${DateFormat('d MMM').format(t)} $time';
}

String fullDateTime(DateTime t) => DateFormat('d MMM y, h:mm:ss a').format(t);

/// "9:41 AM"
String clockTime(DateTime t) => DateFormat.jm().format(t);

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

/// Whole calendar days between [t] and [now] (0 = today).
int daysAgo(DateTime t, {DateTime? now}) => _day(now ?? DateTime.now()).difference(_day(t)).inDays;

/// List section headings: "Today", "Yesterday", "Mon 23 Nov".
String dayGroupLabel(DateTime t, {DateTime? now}) => switch (daysAgo(t, now: now)) {
      0 => 'Today',
      1 => 'Yesterday',
      _ => DateFormat('EEE d MMM').format(t),
    };

/// "Today, 8:15 AM", "Yesterday, 6:30 PM", "23 Nov, 9:05 AM"
String dayAndTime(DateTime t, {DateTime? now}) {
  final d = daysAgo(t, now: now);
  final day = d == 0 ? 'Today' : d == 1 ? 'Yesterday' : DateFormat('d MMM').format(t);
  return '$day, ${clockTime(t)}';
}
