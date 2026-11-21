import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:knotes/core/theme/knotes_theme.dart';

enum PetVisualToastType {
  xp(Icons.auto_awesome_rounded),
  habitDone(Icons.check_circle_rounded),
  goal(Icons.emoji_events_rounded),
  expense(Icons.payments_rounded),
  saving(Icons.savings_rounded);

  final IconData icon;
  const PetVisualToastType(this.icon);

  Color get color => switch (this) {
    xp || goal => KnotesTheme.pop,
    habitDone || saving => KnotesTheme.incomeGreen,
    expense => KnotesTheme.accent,
  };

  /// All three fills are tuned against the accent's own foreground.
  Color get onColor => KnotesTheme.onAccent;
}

class PetVisualToast {
  static OverlayEntry? _current;

  /// Shows one toast at a time: a new one replaces whatever is on screen, so
  /// quick actions never stack them.
  static void show(
    BuildContext context, {
    required PetVisualToastType type,
    String? badgeValue,
  }) {
    HapticFeedback.lightImpact();
    _current?.remove();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _VisualToastWidget(
        type: type,
        badgeValue: badgeValue,
        onDismiss: () {
          if (_current != entry) return;
          entry.remove();
          _current = null;
        },
      ),
    );
    _current = entry;
    Overlay.of(context).insert(entry);
  }
}

class _VisualToastWidget extends StatefulWidget {
  final PetVisualToastType type;
  final String? badgeValue;
  final VoidCallback onDismiss;

  const _VisualToastWidget({
    required this.type,
    this.badgeValue,
    required this.onDismiss,
  });

  @override
  State<_VisualToastWidget> createState() => _VisualToastWidgetState();
}

class _VisualToastWidgetState extends State<_VisualToastWidget>
    with SingleTickerProviderStateMixin {
  static const _life = Duration(milliseconds: 1500);
  late final AnimationController _controller;
  late final AnimationController _countdown;
  late final Animation<double> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );

    _slideAnimation = Tween<double>(begin: -30, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    _fadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _countdown = AnimationController(vsync: this, duration: _life);
    _controller.forward().then((_) {
      if (mounted) _countdown.forward();
    });
    _countdown.addStatusListener((status) async {
      if (status != AnimationStatus.completed || !mounted) return;
      await _controller.reverse();
      widget.onDismiss();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _countdown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 12,
      left: 0,
      right: 0,
      child: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, _slideAnimation.value),
              child: Opacity(opacity: _fadeAnimation.value, child: child),
            );
          },
          child: Material(
            color: Colors.transparent,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(KnotesTheme.radiusLg),
              child: Container(
                color: widget.type.color,
                padding: const EdgeInsets.fromLTRB(12, 7, 12, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.type.icon,
                          size: 16,
                          color: widget.type.onColor,
                        ),
                        if (widget.badgeValue != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            widget.badgeValue!,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: widget.type.onColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Drains over the toast's lifetime so its exit is no surprise.
                    AnimatedBuilder(
                      animation: _countdown,
                      builder: (context, _) => Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: 1 - _countdown.value,
                          child: Container(
                            height: 3,
                            color: widget.type.onColor.withValues(alpha: .55),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
