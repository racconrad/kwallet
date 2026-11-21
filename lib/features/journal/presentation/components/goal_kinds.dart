import 'package:flutter/material.dart';

import 'package:knotes/features/journal/models/goal.dart';

/// 'list' is a sheet-only choice: it is stored as a manual goal with items.
const goalKinds = {
  'habits': (Icons.local_fire_department_outlined, 'Hábitos marcados'),
  'tasks': (Icons.checklist_rounded, 'Tareas de listas'),
  'manual': (Icons.add_chart_rounded, 'Cantidad propia'),
  'list': (Icons.format_list_bulleted_rounded, 'Lista de cosas'),
};

String goalKindOf(Goal goal) => goal.isChecklist ? 'list' : goal.kind;
