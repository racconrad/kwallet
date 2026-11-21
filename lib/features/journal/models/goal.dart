import 'dart:convert';

import 'package:knotes/features/journal/models/journal_day.dart';

typedef GoalItem = ({String title, bool done});

/// A count to reach inside a date window: habit check-ins, finished list
/// tasks, a free counter the user marks by hand, or a checklist of items.
class Goal {
  final String id;
  final String title;
  final String kind;
  final String? habitId;
  final int target;
  final int progress;
  final DateTime startDay;
  final DateTime endDay;
  final String? reminderTime;
  final DateTime createdAt;
  final bool archived;

  /// What the manual counter measures ("páginas"); null counts plain marks.
  final String? unit;

  /// Named steps of a checklist goal ("3 libros"); empty for counters.
  final List<GoalItem> items;

  /// What each manual mark was ("Dune"), oldest first.
  final List<String> entries;

  const Goal({
    required this.id,
    required this.title,
    required this.kind,
    this.habitId,
    required this.target,
    this.progress = 0,
    required this.startDay,
    required this.endDay,
    this.reminderTime,
    required this.createdAt,
    this.archived = false,
    this.unit,
    this.items = const [],
    this.entries = const [],
  });

  bool get isChecklist => items.isNotEmpty;

  bool get reached => progress >= target;
  double get ratio => (progress / target).clamp(0, 1).toDouble();
  bool isExpired(DateTime now) =>
      DateTime(now.year, now.month, now.day).isAfter(endDay);
  int daysLeft(DateTime now) =>
      endDay.difference(DateTime(now.year, now.month, now.day)).inDays + 1;

  Goal toggleItem(int index) {
    final next = [
      for (final (i, item) in items.indexed)
        i == index ? (title: item.title, done: !item.done) : item,
    ];
    return copyWith(
      items: next,
      progress: next.where((item) => item.done).length,
    );
  }

  Goal copyWith({int? progress, List<GoalItem>? items}) => Goal(
    id: id,
    title: title,
    kind: kind,
    habitId: habitId,
    target: target,
    progress: progress ?? this.progress,
    startDay: startDay,
    endDay: endDay,
    reminderTime: reminderTime,
    createdAt: createdAt,
    archived: archived,
    unit: unit,
    items: items ?? this.items,
    entries: entries,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'title': title,
    'kind': kind,
    'habit_id': habitId,
    'target': target,
    'progress': progress,
    'start_day': dayKey(startDay),
    'end_day': dayKey(endDay),
    'reminder_time': reminderTime,
    'created_at': createdAt.toIso8601String(),
    'archived': archived ? 1 : 0,
    'unit': unit,
    'items': items.isEmpty
        ? null
        : jsonEncode([
            for (final item in items) {'title': item.title, 'done': item.done},
          ]),
    'entries': entries.isEmpty ? null : jsonEncode(entries),
  };

  factory Goal.fromMap(Map<String, Object?> map) => Goal(
    id: map['id'] as String,
    title: map['title'] as String,
    kind: map['kind'] as String,
    habitId: map['habit_id'] as String?,
    target: map['target'] as int,
    progress: (map['progress'] as int?) ?? 0,
    startDay: DateTime.parse(map['start_day'] as String),
    endDay: DateTime.parse(map['end_day'] as String),
    reminderTime: map['reminder_time'] as String?,
    createdAt: DateTime.parse(map['created_at'] as String),
    archived: map['archived'] == 1,
    unit: map['unit'] as String?,
    items: [
      for (final item in jsonDecode(map['items'] as String? ?? '[]') as List)
        (title: item['title'] as String, done: item['done'] == true),
    ],
    entries: [
      for (final entry in jsonDecode(map['entries'] as String? ?? '[]') as List)
        entry as String,
    ],
  );
}
