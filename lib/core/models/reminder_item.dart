class ReminderItem {
  const ReminderItem({
    required this.id,
    required this.title,
    required this.scheduledAt,
    required this.createdAt,
    this.isDone = false,
  });

  final String id;
  final String title;
  final DateTime scheduledAt;
  final DateTime createdAt;
  final bool isDone;

  ReminderItem copyWith({
    String? id,
    String? title,
    DateTime? scheduledAt,
    DateTime? createdAt,
    bool? isDone,
  }) {
    return ReminderItem(
      id: id ?? this.id,
      title: title ?? this.title,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      createdAt: createdAt ?? this.createdAt,
      isDone: isDone ?? this.isDone,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'scheduledAt': scheduledAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'isDone': isDone,
    };
  }

  factory ReminderItem.fromMap(Map<String, dynamic> map) {
    return ReminderItem(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      scheduledAt:
          DateTime.tryParse(map['scheduledAt'] as String? ?? '') ??
          DateTime.now(),
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      isDone: map['isDone'] as bool? ?? false,
    );
  }
}
