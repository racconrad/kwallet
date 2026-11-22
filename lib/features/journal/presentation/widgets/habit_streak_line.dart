import 'package:flutter/material.dart';

import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/core/widgets/amount_dialog.dart';
import 'package:knotes/features/journal/models/journal_models.dart';

/// Streak, best streak and, for measured habits, today's amount with a bar
/// that fills as amounts are logged.
class HabitStreakLine extends StatelessWidget {
  final Habit habit;
  final DateTime day;
  final Color color;
  const HabitStreakLine({
    super.key,
    required this.habit,
    required this.day,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final amount = habit.logFor(day)?.amount ?? 0;
    final unit = habit.unit == null ? '' : ' ${habit.unit}';
    final measured = habit.measured
        ? '${formatAmount(amount)}/${formatAmount(habit.dailyTarget!)}$unit · '
        : '';
    final time = habit.reminderTime == null ? '' : ' · ${habit.reminderTime}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(Icons.local_fire_department_outlined, size: 16, color: color),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                '$measured${habit.streak(day)} días · '
                'mejor ${habit.bestStreak}$time',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: KnotesTheme.textSecondary),
              ),
            ),
          ],
        ),
        if (habit.measured)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: (amount / habit.dailyTarget!).clamp(0.0, 1.0)),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (_, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 5,
                color: color,
                backgroundColor: color.withValues(alpha: .15),
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
      ],
    );
  }
}
