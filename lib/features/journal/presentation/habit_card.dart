import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:knotes/app/app_dependencies.dart';
import 'package:knotes/core/mvvm/view_model_state.dart';
import 'package:knotes/features/journal/view_models/journal_actions_view_model.dart';
import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/core/widgets/amount_dialog.dart';
import 'package:knotes/core/widgets/finance_widgets.dart';
import 'package:knotes/core/widgets/pet_visual_toast.dart';
import 'package:knotes/features/journal/models/journal_models.dart';
import 'package:knotes/features/journal/presentation/journal_sheets.dart';

import 'package:knotes/features/journal/presentation/habit_actions.dart';
import 'package:knotes/features/journal/presentation/habit_days_sheet.dart';
import 'package:knotes/features/journal/presentation/widgets/habit_card_menu.dart';
import 'package:knotes/features/journal/presentation/widgets/habit_check_button.dart';
import 'package:knotes/features/journal/presentation/widgets/habit_streak_line.dart';

class HabitCard extends StatefulWidget {
  final Habit habit;
  final DateTime day;
  final VoidCallback? onEdit;
  final bool compact;
  final bool hideStreak;
  const HabitCard({
    super.key,
    required this.habit,
    required this.day,
    this.onEdit,
    this.compact = false,
    this.hideStreak = false,
  });
  @override
  State<HabitCard> createState() => _HabitCardState();
}

class _HabitCardState
    extends ViewModelState<HabitCard, JournalActionsViewModel> {
  @override
  JournalActionsViewModel createViewModel(AppDependencies dependencies) =>
      dependencies.journalActions();
  bool get _busy => model.busy;
  Future<void> _complete() async {
    final habit = widget.habit;
    var reached = true;
    final bool ok;
    if (habit.measured) {
      final entry = await showAmountDialog(
        context,
        title: '¿Cuánto hiciste?',
        unit: habit.unit,
        initial: habit.logFor(widget.day)?.amount ?? habit.dailyTarget,
        decimals: true,
      );
      if (entry == null || !mounted) return;
      reached = entry.amount >= habit.dailyTarget!;
      ok = await model.logAmount(habit, widget.day, entry.amount);
    } else {
      ok = await model.completeHabit(habit, widget.day);
    }
    if (ok) {
      HapticFeedback.lightImpact();
      if (mounted && reached) {
        PetVisualToast.show(
          context,
          type: PetVisualToastType.habitDone,
          badgeValue: '+10 XP',
        );
      }
    } else if (mounted) {
      showFailure(context, model.error ?? 'No se pudo marcar el hábito.');
    }
  }

  void _days() => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => HabitDaysSheet(habit: widget.habit, initialDay: widget.day),
  );
  void _missed() => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => MoodSheet(habit: widget.habit, day: widget.day),
  );

  void _edit() => widget.onEdit != null
      ? widget.onEdit!()
      : editHabit(context, habit: widget.habit);

  Future<void> _delete() async {
    if (!await model.deleteHabit(widget.habit) && mounted) {
      showFailure(context, model.error ?? 'No se pudo eliminar el hábito.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final habit = widget.habit;
    final log = habit.logFor(widget.day);
    final done = log?.completed == true;
    final habitColor = KnotesTheme.readable(Color(habit.colorValue));

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            habitColor.withValues(alpha: done ? .2 : .12),
            KnotesTheme.surface,
          ),
          borderRadius: BorderRadius.circular(KnotesTheme.radiusMd),
          border: Border.all(
            color: habitColor.withValues(alpha: done ? .9 : .55),
            width: 1.5,
          ),
        ),
        // Ink from the buttons must paint above the animated tint.
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    HabitCheckButton(
                      title: habit.title,
                      color: habitColor,
                      done: done,
                      busy: _busy,
                      measured: habit.measured,
                      onPressed: _busy || (done && !habit.measured)
                          ? null
                          : _complete,
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: habitColor.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        getHabitIcon(habit.iconKey),
                        color: habitColor,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            habit.title,
                            style: KnotesTheme.fontTitle.copyWith(fontSize: 17),
                          ),
                          if (!widget.hideStreak)
                            HabitStreakLine(
                              habit: habit,
                              day: widget.day,
                              color: habitColor,
                            ),
                        ],
                      ),
                    ),
                    HabitCardMenu(
                      title: habit.title,
                      onDays: _days,
                      onEdit: _edit,
                      onDelete: _delete,
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!widget.compact || !done)
                        Wrap(
                          spacing: 8,
                          children: [
                            TextButton.icon(
                              onPressed: _busy ? null : _missed,
                              icon: const Icon(
                                Icons.sentiment_neutral_outlined,
                                size: 18,
                              ),
                              label: const Text('No pude'),
                            ),
                            TextButton.icon(
                              onPressed: _busy ? null : _days,
                              icon: const Icon(
                                Icons.date_range_outlined,
                                size: 18,
                              ),
                              label: const Text('Varios días'),
                            ),
                          ],
                        ),
                      if (log != null && !done)
                        Text(
                          '${moodLabels[log.mood] ?? 'Neutral'}'
                          '${log.reason.isEmpty ? '' : ' · ${log.reason}'}',
                          style: TextStyle(color: KnotesTheme.textSecondary),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
