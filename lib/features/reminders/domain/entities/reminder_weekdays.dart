/// Day sets for recurring reminders. Numbers follow [DateTime.weekday]:
/// Monday = 1 ... Sunday = 7.
abstract final class ReminderWeekdays {
  static const Set<int> all = {1, 2, 3, 4, 5, 6, 7};
  static const Set<int> workWeek = {1, 2, 3, 4, 5};
  static const Set<int> weekend = {6, 7};

  static bool sameDays(Set<int> a, Set<int> b) =>
      a.length == b.length && a.containsAll(b);
}
