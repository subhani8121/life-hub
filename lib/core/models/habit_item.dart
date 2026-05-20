class HabitItem {
  const HabitItem({
    required this.id,
    required this.name,
    required this.targetPerWeek,
    required this.createdAt,
    this.completedToday = false,
    this.currentStreak = 0,
    this.lastCheckInAt,
  });

  final String id;
  final String name;
  final int targetPerWeek;
  final DateTime createdAt;
  final bool completedToday;
  final int currentStreak;
  final DateTime? lastCheckInAt;

  HabitItem copyWith({
    String? id,
    String? name,
    int? targetPerWeek,
    DateTime? createdAt,
    bool? completedToday,
    int? currentStreak,
    DateTime? lastCheckInAt,
    bool clearLastCheckInAt = false,
  }) {
    return HabitItem(
      id: id ?? this.id,
      name: name ?? this.name,
      targetPerWeek: targetPerWeek ?? this.targetPerWeek,
      createdAt: createdAt ?? this.createdAt,
      completedToday: completedToday ?? this.completedToday,
      currentStreak: currentStreak ?? this.currentStreak,
      lastCheckInAt: clearLastCheckInAt
          ? null
          : (lastCheckInAt ?? this.lastCheckInAt),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'targetPerWeek': targetPerWeek,
      'createdAt': createdAt.toIso8601String(),
      'completedToday': completedToday,
      'currentStreak': currentStreak,
      'lastCheckInAt': lastCheckInAt?.toIso8601String(),
    };
  }

  factory HabitItem.fromMap(Map<String, dynamic> map) {
    final Object? rawLastCheckInAt = map['lastCheckInAt'];
    return HabitItem(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      targetPerWeek: map['targetPerWeek'] as int? ?? 5,
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      completedToday: map['completedToday'] as bool? ?? false,
      currentStreak: map['currentStreak'] as int? ?? 0,
      lastCheckInAt: rawLastCheckInAt is String
          ? DateTime.tryParse(rawLastCheckInAt)
          : null,
    );
  }
}
