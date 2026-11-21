import 'package:flutter/material.dart';

import 'package:knotes/features/journal/models/journal_day.dart';

class HabitLog {
  final String day;
  final bool completed;
  final String mood;
  final String reason;

  /// How much was done that day, for habits that measure an amount.
  final double? amount;
  const HabitLog({
    required this.day,
    required this.completed,
    this.mood = 'neutral',
    this.reason = '',
    this.amount,
  });
  factory HabitLog.fromMap(Map<String, Object?> map) => HabitLog(
    day: map['day'] as String,
    completed: map['completed'] == 1,
    mood: (map['mood'] as String?) ?? 'neutral',
    reason: (map['reason'] as String?) ?? '',
    amount: (map['amount'] as num?)?.toDouble(),
  );
}

class HabitPalette {
  final String category;
  final List<(String, String)> icons;
  final List<(int, String)> colors;

  const HabitPalette({
    required this.category,
    required this.icons,
    required this.colors,
  });
}

const habitPalettes = [
  HabitPalette(
    category: 'Salud y Naturaleza',
    icons: [
      ('spa_rounded', 'Salud'),
      ('directions_run_rounded', 'Ejercicio'),
      ('fitness_center_rounded', 'Gimnasio'),
      ('self_improvement_rounded', 'Meditación'),
      ('water_drop_rounded', 'Agua'),
      ('bedtime_rounded', 'Descanso'),
    ],
    colors: [
      (0xFF2E7D32, 'Bosque'),
      (0xFF00897B, 'Turquesa'),
      (0xFF0277BD, 'Agua'),
      (0xFF7CB342, 'Brote'),
    ],
  ),
  HabitPalette(
    category: 'Productividad y Mente',
    icons: [
      ('book_rounded', 'Lectura'),
      ('laptop_chromebook_rounded', 'Trabajo'),
      ('menu_book_rounded', 'Estudio'),
      ('alarm_rounded', 'Puntualidad'),
      ('code_rounded', 'Programar'),
      ('school_rounded', 'Aprendizaje'),
    ],
    colors: [
      (0xFF5E35B1, 'Violeta'),
      (0xFF3949AB, 'Índigo'),
      (0xFF8E24AA, 'Ciruela'),
      (0xFF1E88E5, 'Azul cielo'),
    ],
  ),
  HabitPalette(
    category: 'Creatividad y Pasión',
    icons: [
      ('palette_rounded', 'Arte'),
      ('music_note_rounded', 'Música'),
      ('camera_alt_rounded', 'Fotografía'),
      ('brush_rounded', 'Dibujo'),
      ('draw_rounded', 'Escritura'),
      ('mic_rounded', 'Canto y Voz'),
    ],
    colors: [
      (0xFFD81B60, 'Frambuesa'),
      (0xFFE53935, 'Coral'),
      (0xFFF4511E, 'Mandarina'),
      (0xFFAB47BC, 'Orquídea'),
    ],
  ),
  HabitPalette(
    category: 'Energía y Finanzas',
    icons: [
      ('local_fire_department_rounded', 'Racha y Energía'),
      ('savings_rounded', 'Ahorro'),
      ('bolt_rounded', 'Vitalidad'),
      ('emoji_events_rounded', 'Logros'),
      ('coffee_rounded', 'Café matutino'),
      ('eco_rounded', 'Naturaleza'),
    ],
    colors: [
      (0xFFF9A825, 'Ámbar'),
      (0xFFEF6C00, 'Naranja'),
      (0xFF6D4C41, 'Café'),
      (0xFFC0CA33, 'Lima'),
    ],
  ),
  HabitPalette(
    category: 'Equilibrio y Calma',
    icons: [
      ('spa_rounded', 'Armonía'),
      ('check_circle_rounded', 'Constancia'),
      ('favorite_rounded', 'Cuidado'),
      ('psychology_rounded', 'Reflexión'),
      ('wb_sunny_rounded', 'Despertar'),
      ('nights_stay_rounded', 'Rutina noche'),
    ],
    colors: [
      (0xFF546E7A, 'Pizarra'),
      (0xFF00838F, 'Laguna'),
      (0xFF6D8B74, 'Salvia'),
      (0xFF8D6E63, 'Arcilla'),
    ],
  ),
];

IconData getHabitIcon(String? key) {
  return switch (key) {
    'spa_rounded' || 'spa_outlined' => Icons.spa_rounded,
    'directions_run_rounded' => Icons.directions_run_rounded,
    'fitness_center_rounded' => Icons.fitness_center_rounded,
    'self_improvement_rounded' => Icons.self_improvement_rounded,
    'water_drop_rounded' => Icons.water_drop_rounded,
    'bedtime_rounded' => Icons.bedtime_rounded,
    'book_rounded' => Icons.book_rounded,
    'laptop_chromebook_rounded' => Icons.laptop_chromebook_rounded,
    'menu_book_rounded' => Icons.menu_book_rounded,
    'alarm_rounded' => Icons.alarm_rounded,
    'code_rounded' => Icons.code_rounded,
    'school_rounded' => Icons.school_rounded,
    'palette_rounded' => Icons.palette_rounded,
    'music_note_rounded' => Icons.music_note_rounded,
    'camera_alt_rounded' => Icons.camera_alt_rounded,
    'brush_rounded' => Icons.brush_rounded,
    'draw_rounded' => Icons.draw_rounded,
    'mic_rounded' => Icons.mic_rounded,
    'local_fire_department_rounded' => Icons.local_fire_department_rounded,
    'savings_rounded' => Icons.savings_rounded,
    'bolt_rounded' => Icons.bolt_rounded,
    'emoji_events_rounded' => Icons.emoji_events_rounded,
    'coffee_rounded' => Icons.coffee_rounded,
    'eco_rounded' => Icons.eco_rounded,
    _ => Icons.spa_rounded,
  };
}

class Habit {
  final String id;
  final String title;
  final String iconKey;
  final int colorValue;
  final String timeBlock;

  /// Daily reminder as HH:mm, or null when off.
  final String? reminderTime;

  /// ISO weekdays the habit is planned for ("135" = Mon, Wed, Fri); null is
  /// every day. Reminders ring only on these days and streaks skip the rest.
  final String? reminderDays;
  final List<HabitLog> logs;

  /// Amount that fulfils a day ("10" reps); null is a plain yes/no habit.
  final double? dailyTarget;
  final String? unit;

  Habit({
    required this.id,
    required this.title,
    this.iconKey = 'spa_rounded',
    this.colorValue = 0xFF4CAF50,
    this.timeBlock = 'anytime',
    this.reminderTime,
    this.reminderDays,
    this.logs = const [],
    this.dailyTarget,
    this.unit,
  });

  bool get measured => dailyTarget != null;

  bool remindsOn(int weekday) =>
      reminderDays == null || reminderDays!.contains('$weekday');

  // Built once: cards and trackers query many days per frame.
  late final Map<String, HabitLog> _byDay = {
    for (final log in logs) log.day: log,
  };

  IconData get icon => getHabitIcon(iconKey);
  Color get color => Color(colorValue);

  HabitLog? logFor(DateTime date) => _byDay[dayKey(date)];

  bool _done(DateTime day) => _byDay[dayKey(day)]?.completed == true;

  /// Days outside the plan neither extend nor break a streak.
  bool isRestDay(DateTime day) =>
      reminderDays?.isNotEmpty == true && !remindsOn(day.weekday);

  static DateTime _before(DateTime day) =>
      DateTime(day.year, day.month, day.day - 1);

  int streak(DateTime date) {
    var cursor = DateTime(date.year, date.month, date.day);
    if (!_done(cursor)) {
      final log = logFor(date);
      // A partial amount keeps today open; an explicit miss ends the run.
      if (log != null && log.amount == null && !isRestDay(cursor)) return 0;
      cursor = _before(cursor);
    }
    var count = 0;
    // Ends at the first planned day without a check-in; every plan has one.
    while (_done(cursor) || isRestDay(cursor)) {
      if (_done(cursor)) count++;
      cursor = _before(cursor);
    }
    return count;
  }

  /// Longest run of completed planned days ever recorded.
  int get bestStreak {
    final days = [
      for (final log in logs)
        if (log.completed) DateTime.tryParse(log.day),
    ].nonNulls.toList()..sort();
    var best = 0, run = 0;
    DateTime? previous;
    for (final day in days) {
      run = previous != null && _onlyRestBetween(previous, day) ? run + 1 : 1;
      if (run > best) best = run;
      previous = day;
    }
    return best;
  }

  bool _onlyRestBetween(DateTime from, DateTime to) {
    for (var d = _before(to); d.isAfter(from); d = _before(d)) {
      if (!isRestDay(d)) return false;
    }
    return true;
  }
}
