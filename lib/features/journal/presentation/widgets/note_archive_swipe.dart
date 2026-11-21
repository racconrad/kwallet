import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/features/journal/models/journal_models.dart';

/// Swipe a note sideways to archive it, or to bring an archived one back.
class NoteArchiveSwipe extends StatelessWidget {
  final PersonalNote note;
  final Future<bool> Function(PersonalNote note, bool archived) onArchive;
  final Widget child;
  const NoteArchiveSwipe({
    super.key,
    required this.note,
    required this.onArchive,
    required this.child,
  });

  Widget _hint(Alignment alignment) => Container(
    alignment: alignment,
    padding: const EdgeInsets.symmetric(horizontal: 18),
    decoration: BoxDecoration(
      color: KnotesTheme.popLight,
      borderRadius: BorderRadius.circular(KnotesTheme.radiusMd),
    ),
    child: Icon(
      note.archived ? Icons.unarchive_outlined : Icons.archive_outlined,
      color: KnotesTheme.textPrimary,
    ),
  );

  @override
  Widget build(BuildContext context) => Dismissible(
    key: ValueKey('archive-${note.id}'),
    background: _hint(Alignment.centerLeft),
    secondaryBackground: _hint(Alignment.centerRight),
    // The list reloads without the note, so the card itself never dismisses.
    confirmDismiss: (_) async {
      final messenger = ScaffoldMessenger.of(context);
      final archive = !note.archived;
      final ok = await onArchive(note, archive);
      if (ok) HapticFeedback.lightImpact();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              !ok
                  ? 'No se pudo archivar la nota.'
                  : archive
                  ? 'Nota archivada'
                  : 'Nota restaurada',
            ),
            action: ok
                ? SnackBarAction(
                    label: 'Deshacer',
                    onPressed: () => onArchive(note, !archive),
                  )
                : null,
          ),
        );
      return false;
    },
    child: child,
  );
}
