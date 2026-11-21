import 'package:flutter/material.dart';

import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/features/bodega/view_models/home_view_model.dart';

/// The pet's current state as one icon, shown for a moment after a tap.
class PetDialogueBubble extends StatelessWidget {
  final HomeViewModel controller;
  final bool isAnnoyed;
  final bool visible;

  /// XP just earned by the tap; takes over the bubble when present.
  final String? reward;

  const PetDialogueBubble({
    super.key,
    required this.controller,
    this.isAnnoyed = false,
    this.visible = true,
    this.reward,
  });

  ({IconData icon, Color color, String? count, String label}) _status() {
    if (isAnnoyed) {
      return (
        icon: Icons.close_rounded,
        color: KnotesTheme.expenseRed,
        count: null,
        label: 'Molesto',
      );
    }
    if (reward != null) {
      return (
        icon: Icons.auto_awesome_rounded,
        color: KnotesTheme.pop,
        count: reward,
        label: reward!,
      );
    }
    final hour = DateTime.now().hour;
    if (hour >= 22 || hour < 6) {
      return (
        icon: Icons.bedtime_rounded,
        color: KnotesTheme.accent,
        count: null,
        label: 'Con sueño',
      );
    }
    if (controller.limit > 0 && controller.spent > controller.limit) {
      return (
        icon: Icons.priority_high_rounded,
        color: KnotesTheme.expenseRed,
        count: null,
        label: 'Presupuesto superado',
      );
    }
    final pending = controller.pendingHabitsCount;
    if (pending > 0) {
      return (
        icon: Icons.local_fire_department_rounded,
        color: KnotesTheme.pop,
        count: '$pending',
        label: '$pending hábitos pendientes',
      );
    }
    if (controller.totalHabitsToday > 0) {
      return (
        icon: Icons.auto_awesome_rounded,
        color: KnotesTheme.pop,
        count: null,
        label: 'Hábitos completos',
      );
    }
    return (
      icon: Icons.sentiment_satisfied_rounded,
      color: KnotesTheme.accent,
      count: null,
      label: 'Contento',
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = _status();
    return AnimatedScale(
      scale: visible ? 1 : 0,
      alignment: Alignment.bottomCenter,
      duration: Duration(
        milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 180,
      ),
      curve: Curves.easeOutBack,
      child: Semantics(
        label: visible ? status.label : null,
        liveRegion: visible,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: KnotesTheme.surface,
                borderRadius: BorderRadius.circular(KnotesTheme.radiusSm),
                border: Border.all(color: status.color, width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(status.icon, size: 16, color: status.color),
                  if (status.count != null) ...[
                    const SizedBox(width: 3),
                    Text(
                      status.count!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: KnotesTheme.textPrimary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            CustomPaint(
              size: const Size(8, 5),
              painter: _BubblePointerPainter(color: status.color),
            ),
          ],
        ),
      ),
    );
  }
}

class _BubblePointerPainter extends CustomPainter {
  final Color color;
  _BubblePointerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BubblePointerPainter oldDelegate) =>
      color != oldDelegate.color;
}
