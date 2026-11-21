import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/core/widgets/finance_widgets.dart';
import 'package:knotes/core/widgets/pet_visual_toast.dart';
import 'package:knotes/features/journal/models/journal_models.dart';

import 'package:knotes/features/journal/presentation/components/goal_sheet.dart';
import 'package:knotes/features/journal/presentation/components/goal_kinds.dart';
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
  final Future<bool> Function(Goal goal) onMark;
  final Future<bool> Function(Goal goal, bool archived) onArchive;
  final int? limit;
  const GoalsSection({
    super.key,
    required this.goals,
    required this.habits,
    required this.onMark,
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
              'Ponte un reto con plazo: «10 tareas esta semana» o «20 días de lectura este mes».',
              style: TextStyle(color: KnotesTheme.textSecondary),
            ),
          ),
        for (final goal in shown)
          _GoalTile(
            key: ValueKey(goal.id),
            goal: goal,
            habit: habits.where((h) => h.id == goal.habitId).firstOrNull,
            onMark: onMark,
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
                _GoalTile(
                  key: ValueKey(goal.id),
                  goal: goal,
                  habit: habits.where((h) => h.id == goal.habitId).firstOrNull,
                  onMark: onMark,
                                    onArchive: onArchive,
                  onEdit: () => editGoal(context, goal: goal, habits: habits),
                ),
            ],
          ),
      ],
    );
  }
}

class _GoalTile extends StatefulWidget {
  final Goal goal;
  final Habit? habit;
  final Future<bool> Function(Goal goal) onMark;
  final Future<bool> Function(Goal goal, bool archived) onArchive;
  final VoidCallback onEdit;
  const _GoalTile({
    super.key,
    required this.goal,
    required this.habit,
    required this.onMark,
    required this.onArchive,
    required this.onEdit,
  });

  @override
  State<_GoalTile> createState() => _GoalTileState();
}

class _GoalTileState extends State<_GoalTile>
    with SingleTickerProviderStateMixin {
  late final _trophy = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
    value: 1,
  );

  @override
  void didUpdateWidget(_GoalTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.goal.reached || !widget.goal.reached) return;
    // Overlay and haptics cannot run while the tree is still building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      if (!MediaQuery.disableAnimationsOf(context)) _trophy.forward(from: 0);
      PetVisualToast.show(
        context,
        type: PetVisualToastType.goal,
        badgeValue: '+30 XP',
      );
    });
  }

  @override
  void dispose() {
    _trophy.dispose();
    super.dispose();
  }

  Future<void> _archive(bool archived) async {
    HapticFeedback.lightImpact();
    final ok = await widget.onArchive(widget.goal, archived);
    if (!ok && mounted) showFailure(context, 'No se pudo archivar la meta.');
  }

  @override
  Widget build(BuildContext context) {
    final goal = widget.goal;
    final habit = widget.habit;
    final left = goal.daysLeft(DateTime.now());
    final expired = goal.isExpired(DateTime.now());
    final source = goal.kind == 'habits'
        ? habit?.title ?? 'Cualquier hábito'
        : goalKinds[goal.kind]!.$2;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: goal.reached ? KnotesTheme.popLight : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KnotesTheme.radiusMd),
        side: BorderSide(
          color: goal.reached ? KnotesTheme.pop : KnotesTheme.border,
          width: 1.5,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(KnotesTheme.radiusMd),
        onTap: widget.onEdit,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ScaleTransition(
                    scale: Tween(begin: 2.2, end: 1.0).animate(
                      CurvedAnimation(
                        parent: _trophy,
                        curve: Curves.elasticOut,
                      ),
                    ),
                    child: Icon(
                      goal.reached
                          ? Icons.emoji_events_rounded
                          : goalKinds[goal.kind]!.$1,
                      color: goal.reached
                          ? KnotesTheme.pop
                          : KnotesTheme.accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '$source · ${goal.reached
                              ? '¡Lograda!'
                              : expired
                              ? 'Vencida'
                              : left <= 1
                              ? 'último día'
                              : 'quedan $left días'}'
                          '${goal.reminderTime == null ? '' : ' · ${goal.reminderTime}'}',
                          style: TextStyle(
                            color: KnotesTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${goal.progress}/${goal.target}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (goal.archived)
                    IconButton(
                      tooltip: 'Restaurar meta',
                      onPressed: () => _archive(false),
                      icon: const Icon(Icons.unarchive_outlined),
                    )
                  else if (goal.reached && !expired)
                    IconButton(
                      tooltip: 'Archivar meta',
                      onPressed: () => _archive(true),
                      icon: const Icon(Icons.archive_outlined),
                    )
                  else if (goal.kind == 'manual' && !expired)
                    IconButton(
                      tooltip: 'Marcar uno más',
                      onPressed: () async {
                        HapticFeedback.lightImpact();
                        final ok = await widget.onMark(goal);
                        if (!ok && context.mounted) {
                          showFailure(context, 'No se pudo marcar la meta.');
                        }
                      },
                      icon: const Icon(Icons.add_circle_outline_rounded),
                    )
                  else
                    const SizedBox(width: 12),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: goal.ratio),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  builder: (_, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 6,
                    color: goal.reached ? KnotesTheme.pop : null,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
