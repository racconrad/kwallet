import 'package:flutter/material.dart';

import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/features/journal/models/goal.dart';

/// Named steps of a checklist goal, e.g. the books of «Leer 3 libros».
class GoalItemsEditor extends StatefulWidget {
  final List<GoalItem> items;
  final ValueChanged<List<GoalItem>> onChanged;
  const GoalItemsEditor({
    super.key,
    required this.items,
    required this.onChanged,
  });

  @override
  State<GoalItemsEditor> createState() => _GoalItemsEditorState();
}

class _GoalItemsEditorState extends State<GoalItemsEditor> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _add() {
    final title = _input.text.trim();
    if (title.isEmpty) return;
    widget.onChanged([...widget.items, (title: title, done: false)]);
    _input.clear();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _input,
        maxLength: 80,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _add(),
        decoration: InputDecoration(
          labelText: 'Agregar elemento',
          hintText: 'Ej. Cien años de soledad',
          suffixIcon: IconButton(
            tooltip: 'Agregar',
            onPressed: _add,
            icon: const Icon(Icons.add_rounded),
          ),
        ),
      ),
      if (widget.items.isEmpty)
        Text(
          'La meta se logra cuando marques todos los elementos.',
          style: TextStyle(color: KnotesTheme.textSecondary),
        ),
      for (final (i, item) in widget.items.indexed)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            item.done
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: item.done ? KnotesTheme.accent : KnotesTheme.textSecondary,
          ),
          title: Text(item.title),
          trailing: IconButton(
            tooltip: 'Quitar',
            onPressed: () => widget.onChanged([...widget.items]..removeAt(i)),
            icon: const Icon(Icons.close_rounded),
          ),
        ),
    ],
  );
}
