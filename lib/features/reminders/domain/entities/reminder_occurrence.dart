enum OccurrenceKind { regular, snooze }

class ReminderOccurrence {
  final int id;
  final int reminderId;
  final DateTime scheduledAt;
  final OccurrenceKind kind;
  const ReminderOccurrence({
    required this.id,
    required this.reminderId,
    required this.scheduledAt,
    required this.kind,
  });
}
