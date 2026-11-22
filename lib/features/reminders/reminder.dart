class Reminder {
  const Reminder({
    required this.id,
    required this.title,
    required this.notes,
    required this.dueAt,
  });

  final int id;
  final String title;
  final String notes;
  final DateTime dueAt;

  Map<String, Object> toJson() => {
    'id': id,
    'title': title,
    'notes': notes,
    'dueAt': dueAt.toIso8601String(),
  };

  factory Reminder.fromJson(Map<String, dynamic> json) => Reminder(
    id: json['id'] as int,
    title: json['title'] as String,
    notes: json['notes'] as String,
    dueAt: DateTime.parse(json['dueAt'] as String),
  );

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.id == id &&
      other.title == title &&
      other.notes == notes &&
      other.dueAt == dueAt;

  @override
  int get hashCode => Object.hash(id, title, notes, dueAt);
}
