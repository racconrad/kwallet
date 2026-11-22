import 'package:flutter/material.dart';

import 'package:knotes/core/widgets/menu_label.dart';

/// Overflow menu of a habit card. Deleting asks first because the habit's
/// logged days go with it.
class HabitCardMenu extends StatelessWidget {
  final String title;
  final VoidCallback onDays;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const HabitCardMenu({
    super.key,
    required this.title,
    required this.onDays,
    required this.onEdit,
    required this.onDelete,
  });

  Future<void> _confirmDelete(BuildContext context) async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar hábito?'),
        content: const Text('También se borrarán sus días registrados.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (remove == true) onDelete();
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    tooltip: 'Opciones de $title',
    onSelected: (value) => switch (value) {
      'days' => onDays(),
      'edit' => onEdit(),
      _ => _confirmDelete(context),
    },
    itemBuilder: (_) => [
      menuItem('days', Icons.event_available_outlined, 'Marcar varios días'),
      menuItem('edit', Icons.edit_outlined, 'Editar'),
      menuItem(
        'delete',
        Icons.delete_outline_rounded,
        'Eliminar',
        danger: true,
      ),
    ],
  );
}
