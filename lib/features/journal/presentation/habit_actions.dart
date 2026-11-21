import 'package:flutter/material.dart';

import 'package:knotes/features/journal/models/journal_models.dart';
import 'package:knotes/features/journal/presentation/journal_sheets.dart';
import 'package:knotes/core/widgets/full_screen_route.dart';

Future<void> editHabit(BuildContext context, {Habit? habit}) async {
  await showFullScreen(
    context,
    (_) => HabitSheet(initial: habit?.title ?? '', habit: habit),
  );
}
