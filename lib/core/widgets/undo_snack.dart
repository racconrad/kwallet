import 'package:flutter/material.dart';

import 'package:knotes/core/theme/knotes_theme.dart';

/// Snackbar with an undo action and a bar that drains until it hides.
void showUndoSnack(
  BuildContext context, {
  required String message,
  required VoidCallback onUndo,
  Duration duration = const Duration(seconds: 3),
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      duration: duration,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(message),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 1, end: 0),
            duration: duration,
            builder: (context, value, _) => ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 3,
                color: KnotesTheme.surface,
                backgroundColor: KnotesTheme.surface.withValues(alpha: .25),
              ),
            ),
          ),
        ],
      ),
      action: SnackBarAction(label: 'Deshacer', onPressed: onUndo),
    ),
  );
}
