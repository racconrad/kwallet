import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/core/widgets/amount_dialog.dart';
import 'package:knotes/core/widgets/finance_widgets.dart';
import 'package:knotes/core/widgets/pet_visual_toast.dart';
import 'package:knotes/features/journal/models/journal_models.dart';
import 'package:knotes/features/journal/presentation/components/goal_kinds.dart';

class GoalTile extends StatefulWidget {
  final Goal goal;
  final Habit? habit;
  final Future<bool> Function(Goal goal, int delta, String? note) onMark;
  final Future<bool> Function(Goal goal, int index) onToggleItem;
  final Future<bool> Function(Goal goal, bool archived) onArchive;
  final VoidCallback onEdit;
  const GoalTile({
    super.key,
    required this.goal,
    required this.habit,
    required this.onMark,
    required this.onToggleItem,
    required this.onArchive,
    required this.onEdit,
  });

  @override
  State<GoalTile> createState() => _GoalTileState();
}

class _GoalTileState extends State<GoalTile>
    with SingleTickerProviderStateMixin {
  late final _trophy = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
    value: 1,
  );

  @override
  void didUpdateWidget(GoalTile oldWidget) {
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

  Future<void> _mark() async {
    final goal = widget.goal;
    final entry = await showAmountDialog(
      context,
      title: goal.unit == null ? 'Sumar a la meta' : 'Sumar ${goal.unit}',
      unit: goal.unit,
      initial: 1,
      noteLabel: '¿Cuál? (opcional)',
    );
    final delta = entry?.amount.round() ?? 0;
    if (delta == 0 || !mounted) return;
    HapticFeedback.lightImpact();
    final ok = await widget.onMark(goal, delta, entry!.note);
    if (!ok && mounted) showFailure(context, 'No se pudo marcar la meta.');
  }

  Future<void> _toggle(int index) async {
    HapticFeedback.selectionClick();
    final ok = await widget.onToggleItem(widget.goal, index);
    if (!ok && mounted) showFailure(context, 'No se pudo marcar el elemento.');
  }

  @override
  Widget build(BuildContext context) {
    final goal = widget.goal;
    final habit = widget.habit;
    final kind = goalKindOf(goal);
    final left = goal.daysLeft(DateTime.now());
    final expired = goal.isExpired(DateTime.now());
    final open = !expired && !goal.archived;
    final source = goal.kind == 'habits'
        ? habit?.title ?? 'Cualquier hábito'
        : goalKinds[kind]!.$2;
    final unit = goal.unit == null ? '' : ' ${goal.unit}';
    final remaining = goal.target - goal.progress;
    final pace = kind == 'manual' && open && !goal.reached && left > 0
        ? '≈ ${(remaining / left).ceil()}$unit por día'
        : null;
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
                          : goalKinds[kind]!.$1,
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
                          '${pace == null ? '' : ' · $pace'}'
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
                    '${goal.progress}/${goal.target}$unit',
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
                  else if (kind == 'manual' && !expired)
                    IconButton(
                      tooltip: 'Sumar a la meta',
                      onPressed: _mark,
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
              for (final entry in goal.entries)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: KnotesTheme.accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(entry)),
                    ],
                  ),
                ),
              for (final (i, item) in goal.items.indexed)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: item.done,
                  onChanged: open ? (_) => _toggle(i) : null,
                  title: Text(
                    item.title,
                    style: TextStyle(
                      decoration: item.done ? TextDecoration.lineThrough : null,
                      color: item.done ? KnotesTheme.textSecondary : null,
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
