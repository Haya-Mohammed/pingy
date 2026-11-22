class LocalNotification {
  final int id;
  final String title;
  final String body;
  final DateTime? scheduledDate;
  final Map<String, dynamic> payload;

  const LocalNotification({
    required this.id,
    required this.title,
    required this.body,
    this.scheduledDate,
    this.payload = const {},
  });
}
