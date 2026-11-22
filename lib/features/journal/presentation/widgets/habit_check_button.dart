import 'package:flutter/material.dart';

/// The round check of a habit card. It pops when the day turns done.
class HabitCheckButton extends StatefulWidget {
  final String title;
  final Color color;
  final bool done;
  final bool busy;
  final bool measured;
  final VoidCallback? onPressed;
  const HabitCheckButton({
    super.key,
    required this.title,
    required this.color,
    required this.done,
    required this.busy,
    required this.measured,
    required this.onPressed,
  });

  @override
  State<HabitCheckButton> createState() => _HabitCheckButtonState();
}

class _HabitCheckButtonState extends State<HabitCheckButton>
    with SingleTickerProviderStateMixin {
  late final _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final _scale = TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.28,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 35,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.28,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.elasticOut)),
      weight: 65,
    ),
  ]).animate(_pop);

  @override
  void didUpdateWidget(HabitCheckButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.done && widget.done && !_reduced) _pop.forward(from: 0);
  }

  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    final duration = Duration(milliseconds: _reduced ? 0 : 220);
    return Semantics(
      checked: widget.done,
      label: 'Marcar ${widget.title}',
      child: ScaleTransition(
        scale: _scale,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: widget.done ? .28 : .12),
            border: Border.all(
              color: color.withValues(alpha: widget.done ? .9 : .35),
              width: 1.5,
            ),
          ),
          child: IconButton(
            tooltip: widget.measured
                ? 'Anotar cantidad'
                : widget.done
                ? 'Completado'
                : 'Marcar como hecho',
            onPressed: widget.onPressed,
            icon: AnimatedSwitcher(
              duration: duration,
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (child, animation) => RotationTransition(
                turns: Tween(begin: -.12, end: 0.0).animate(animation),
                child: ScaleTransition(scale: animation, child: child),
              ),
              child: widget.busy
                  ? const SizedBox.square(
                      key: ValueKey('busy'),
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      widget.done
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      key: ValueKey(widget.done),
                      color: color,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
