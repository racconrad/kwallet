import 'package:flutter/material.dart';

import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/features/journal/models/journal_models.dart';

Duration _motion(BuildContext context, int ms) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: ms);

/// Animated progress bar and counter of a goal tile.
class GoalProgressBar extends StatelessWidget {
  final Goal goal;
  const GoalProgressBar({super.key, required this.goal});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: goal.ratio),
      duration: _motion(context, 500),
      curve: Curves.easeOutCubic,
      builder: (_, value, _) => LinearProgressIndicator(
        value: value,
        minHeight: 6,
        color: goal.reached ? KnotesTheme.pop : null,
        borderRadius: BorderRadius.circular(6),
      ),
    ),
  );
}

/// The `progress/target` label; a new count rolls in from below.
class GoalCount extends StatelessWidget {
  final Goal goal;
  const GoalCount({super.key, required this.goal});

  @override
  Widget build(BuildContext context) {
    final unit = goal.unit == null ? '' : ' ${goal.unit}';
    return AnimatedSwitcher(
      duration: _motion(context, 260),
      transitionBuilder: (child, animation) => ClipRect(
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .6),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
          child: FadeTransition(opacity: animation, child: child),
        ),
      ),
      child: Text(
        '${goal.progress}/${goal.target}$unit',
        key: ValueKey(goal.progress),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// What was logged for a goal and its checklist; rows grow in smoothly.
class GoalTileDetails extends StatelessWidget {
  final Goal goal;
  final bool open;
  final ValueChanged<int> onToggle;
  const GoalTileDetails({
    super.key,
    required this.goal,
    required this.open,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: _motion(context, 240),
    curve: Curves.easeOutCubic,
    alignment: Alignment.topCenter,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in goal.entries)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Icon(Icons.check_rounded, size: 18, color: KnotesTheme.accent),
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
            onChanged: open ? (_) => onToggle(i) : null,
            title: AnimatedDefaultTextStyle(
              duration: _motion(context, 200),
              style: DefaultTextStyle.of(context).style.copyWith(
                decoration: item.done ? TextDecoration.lineThrough : null,
                color: item.done
                    ? KnotesTheme.textSecondary
                    : KnotesTheme.textPrimary,
              ),
              child: Text(item.title),
            ),
          ),
      ],
    ),
  );
}
