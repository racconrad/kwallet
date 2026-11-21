import 'dart:convert';

import 'package:flutter/painting.dart';

import 'package:knotes/core/widgets/amount_dialog.dart';
import 'package:knotes/features/journal/models/journal_models.dart';

/// Snapshot the Android habit widgets render and mark without the app open.
/// Colours are pre-lightened because the widgets always sit on a dark card.
String habitWidgetPayload(List<Habit> habits, DateTime today) {
  final day = dayKey(today);
  return jsonEncode({
    'day': day,
    'habits': [
      for (final habit in habits)
        {
          'id': habit.id,
          'title': habit.title,
          'color': HSLColor.fromColor(habit.color)
              .withLightness(
                HSLColor.fromColor(habit.color).lightness.clamp(.72, 1),
              )
              .toColor()
              .toARGB32(),
          'days': habit.reminderDays ?? '',
          'done': habit.logFor(today)?.completed == true,
          'streak': habit.streak(today),
          'measured': habit.measured,
          'progress': habit.measured
              ? '${formatAmount(habit.logFor(today)?.amount ?? 0)}/'
                    '${formatAmount(habit.dailyTarget!)}'
                    '${habit.unit == null ? '' : ' ${habit.unit}'}'
              : '',
        },
    ],
  });
}
