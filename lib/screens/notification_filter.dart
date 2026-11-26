import '../api/models.dart';
import '../util/time.dart';

enum TimeRange {
  today('Today'),
  week('7 days'),
  month('30 days'),
  all('All');

  const TimeRange(this.label);
  final String label;
}

/// What the list shows. Applied on the phone for now.
// TODO(backend): send priority/range/source/unread as query parameters once the API supports them.
class NotificationFilter {
  const NotificationFilter({
    this.priorities = const {},
    this.range = TimeRange.all,
    this.sources = const {},
    this.unreadOnly = false,
  });

  /// Empty = every priority.
  final Set<Priority> priorities;
  final TimeRange range;

  /// Empty = every source.
  final Set<String> sources;
  final bool unreadOnly;

  bool get isDefault => priorities.isEmpty && !hasMoreThanPriority;

  /// Something set in the filter sheet beyond the priority chips; marks the filter button.
  bool get hasMoreThanPriority => range != TimeRange.all || sources.isNotEmpty || unreadOnly;

  NotificationFilter copyWith({Set<Priority>? priorities, TimeRange? range, Set<String>? sources, bool? unreadOnly}) =>
      NotificationFilter(
        priorities: priorities ?? this.priorities,
        range: range ?? this.range,
        sources: sources ?? this.sources,
        unreadOnly: unreadOnly ?? this.unreadOnly,
      );

  bool matches(AppNotification n, {DateTime? now}) {
    if (priorities.isNotEmpty && !priorities.contains(n.priority)) return false;
    if (sources.isNotEmpty && !sources.contains(n.source)) return false;
    if (unreadOnly && n.isRead) return false;
    final days = daysAgo(n.occurredAt, now: now);
    return switch (range) {
      TimeRange.today => days == 0,
      TimeRange.week => days < 7,
      TimeRange.month => days < 30,
      TimeRange.all => true,
    };
  }
}
