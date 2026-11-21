import 'package:flutter/material.dart';

import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/features/journal/models/journal_models.dart';

import 'package:knotes/features/journal/presentation/components/goal_sheet.dart';
import 'package:knotes/features/journal/presentation/components/goal_tile.dart';
import 'package:knotes/core/widgets/full_screen_route.dart';

export 'components/goal_sheet.dart' show GoalSheet;
export 'components/goal_kinds.dart' show goalKinds;

Future<void> editGoal(
  BuildContext context, {
  Goal? goal,
  required List<Habit> habits,
}) => showFullScreen(context, (_) => GoalSheet(goal: goal, habits: habits));

class GoalsSection extends StatelessWidget {
  final List<Goal> goals;
  final List<Habit> habits;
  final Future<bool> Function(Goal goal, int delta, String? note) onMark;
  final Future<bool> Function(Goal goal, int index) onToggleItem;
  final Future<bool> Function(Goal goal, bool archived) onArchive;
  final int? limit;
  const GoalsSection({
    super.key,
    required this.goals,
    required this.habits,
    required this.onMark,
    required this.onToggleItem,
    required this.onArchive,
    this.limit,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final past = goals.where((g) => g.archived || g.isExpired(now)).toList();
    final active = goals.where((g) => !past.contains(g)).toList();
    final shown = limit == null ? active : active.take(limit!).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Metas',
                style: KnotesTheme.fontTitle.copyWith(fontSize: 20),
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'Nueva meta',
              onPressed: () => editGoal(context, habits: habits),
              icon: const Icon(Icons.flag_outlined),
            ),
          ],
        ),
        if (active.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Ponte un reto con plazo: «20 días de lectura este mes», «300 páginas» o «Leer 3 libros» con su lista.',
              style: TextStyle(color: KnotesTheme.textSecondary),
            ),
          ),
        for (final goal in shown)
          GoalTile(
            key: ValueKey(goal.id),
            goal: goal,
            habit: habits.where((h) => h.id == goal.habitId).firstOrNull,
            onMark: onMark,
            onToggleItem: onToggleItem,
            onArchive: onArchive,
            onEdit: () => editGoal(context, goal: goal, habits: habits),
          ),
        if (past.isNotEmpty && limit == null)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Historial de metas'),
            subtitle: Text(
              'Logradas: ${past.where((g) => g.reached).length} · '
              'Vencidas: ${past.where((g) => !g.reached).length}',
            ),
            children: [
              for (final goal in past)
                GoalTile(
                  key: ValueKey(goal.id),
                  goal: goal,
                  habit: habits.where((h) => h.id == goal.habitId).firstOrNull,
                  onMark: onMark,
                  onToggleItem: onToggleItem,
                  onArchive: onArchive,
                  onEdit: () => editGoal(context, goal: goal, habits: habits),
                ),
            ],
          ),
      ],
    );
  }
}
