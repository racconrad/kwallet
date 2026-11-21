import 'dart:convert';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knotes/core/services/habit_widget_payload.dart';
import 'package:knotes/features/journal/models/journal_models.dart';

void main() {
  test('Widget payload carries today state, plan days and amounts', () {
    final today = DateTime(2026, 11, 21);
    final payload = jsonDecode(
      habitWidgetPayload([
        Habit(
          id: 'read',
          title: 'Leer',
          colorValue: 0xFF2E7D32,
          reminderDays: '135',
          logs: const [HabitLog(day: '2026-11-21', completed: true)],
        ),
        Habit(
          id: 'reps',
          title: 'Flexiones',
          dailyTarget: 10,
          unit: 'reps',
          logs: const [
            HabitLog(day: '2026-11-21', completed: false, amount: 4),
          ],
        ),
      ], today),
    ) as Map<String, dynamic>;
    final [read, reps] = payload['habits'] as List;
    expect(payload['day'], '2026-11-21');
    expect((read['done'], read['days'], read['streak']), (true, '135', 1));
    expect(read['progress'], '');
    // Widgets sit on a dark card, so colours arrive lightened.
    expect(
      HSLColor.fromColor(Color(read['color'] as int)).lightness,
      greaterThanOrEqualTo(.72),
    );
    expect((reps['done'], reps['measured']), (false, true));
    expect(reps['progress'], '4/10 reps');
  });
}
