import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/core/widgets/menu_label.dart';
import 'package:knotes/features/journal/models/journal_models.dart';

/// Compact note tile for the two-column grid in "Mi espacio".
class NoteCard extends StatelessWidget {
  final PersonalNote note;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onDelete;
  const NoteCard({
    super.key,
    required this.note,
    required this.onOpen,
    required this.onEdit,
    required this.onArchive,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final noteColor = note.colorValue != 0
        ? KnotesTheme.readable(Color(note.colorValue))
        : KnotesTheme.accent;
    final bgTint = note.colorValue != 0
        ? Color.alphaBlend(
            noteColor.withValues(alpha: 0.12),
            KnotesTheme.surface,
          )
        : KnotesTheme.surface;
    final borderTint = note.colorValue != 0
        ? noteColor.withValues(alpha: 0.55)
        : KnotesTheme.border.withValues(alpha: 0.65);

    return Material(
      color: bgTint,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KnotesTheme.radiusMd),
        side: BorderSide(
          color: borderTint,
          width: note.colorValue != 0 ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(KnotesTheme.radiusMd),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: noteColor.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      getNoteIcon(note.iconKey),
                      color: noteColor,
                      size: 16,
                    ),
                  ),
                  const Spacer(),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    iconSize: 18,
                    tooltip: 'Acciones',
                    onSelected: (value) => switch (value) {
                      'edit' => onEdit(),
                      'archive' => onArchive(),
                      _ => onDelete(),
                    },
                    itemBuilder: (_) => [
                      menuItem('edit', Icons.edit_outlined, 'Editar'),
                      menuItem(
                        'archive',
                        note.archived
                            ? Icons.unarchive_outlined
                            : Icons.archive_outlined,
                        note.archived ? 'Restaurar' : 'Archivar',
                      ),
                      menuItem(
                        'delete',
                        Icons.delete_outline_rounded,
                        'Eliminar',
                        danger: true,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                note.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              if (note.body.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  note.body,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: KnotesTheme.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
              if (note.items.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 13,
                      color: noteColor,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${note.items.where((i) => i.done).length}/${note.items.length} hechas',
                        style: TextStyle(
                          fontSize: 11,
                          color: KnotesTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 6),
              Text(
                DateFormat('d MMM', 'es').format(note.updatedAt),
                style: TextStyle(
                  fontSize: 10,
                  color: KnotesTheme.textSecondary.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
