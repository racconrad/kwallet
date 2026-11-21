import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:knotes/app/app_dependencies.dart';
import 'package:knotes/core/mvvm/view_model_state.dart';
import 'package:knotes/features/journal/view_models/journal_actions_view_model.dart';
import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/core/widgets/amount_dialog.dart';
import 'package:knotes/core/widgets/finance_widgets.dart';
import 'package:knotes/features/journal/models/journal_models.dart';
import 'package:knotes/features/journal/presentation/widgets/habit_color_swatch.dart';
import 'package:knotes/features/journal/presentation/widgets/habit_time_block_selector.dart';

class HabitSheet extends StatefulWidget {
  final String initial;
  final Habit? habit;
  const HabitSheet({super.key, required this.initial, this.habit});
  @override
  State<HabitSheet> createState() => _HabitSheetState();
}

class _HabitSheetState
    extends ViewModelState<HabitSheet, JournalActionsViewModel> {
  @override
  JournalActionsViewModel createViewModel(AppDependencies dependencies) =>
      dependencies.journalActions();
  late final _title = TextEditingController(text: widget.initial);
  late String _iconKey = widget.habit?.iconKey ?? 'spa_rounded';
  late int _colorValue = widget.habit?.colorValue ?? 0xFF4CAF50;
  late String _timeBlock = widget.habit?.timeBlock ?? 'anytime';
  late String? _reminder = widget.habit?.reminderTime;
  late bool _measured = widget.habit?.measured ?? false;
  late final _target = TextEditingController(
    text: widget.habit?.dailyTarget == null
        ? ''
        : formatAmount(widget.habit!.dailyTarget!),
  );
  late final _unit = TextEditingController(text: widget.habit?.unit ?? '');
  late final Set<int> _days = {
    for (final d in (widget.habit?.reminderDays ?? '1234567').split(''))
      int.parse(d),
  };
  int _selectedCategoryIndex = 0;

  Future<void> _pickReminder() async {
    final parts = (_reminder ?? '20:00').split(':');
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts.first) ?? 20,
        minute: int.tryParse(parts.last) ?? 0,
      ),
    );
    if (time != null && mounted) {
      setState(
        () => _reminder =
            '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
      );
    }
  }

  @override
  void initState() {
    super.initState();
    // Match initial category if editing
    for (var i = 0; i < habitPalettes.length; i++) {
      if (habitPalettes[i].icons.any((ic) => ic.$1 == _iconKey) ||
          habitPalettes[i].colors.any((c) => c.$1 == _colorValue)) {
        _selectedCategoryIndex = i;
        break;
      }
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _target.dispose();
    _unit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentPalette = habitPalettes[_selectedCategoryIndex];
    // Same lightness shift the habit card uses, so the preview matches it.
    final color = KnotesTheme.readable(Color(_colorValue));
    return SheetBody(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                ),
                child: Icon(getHabitIcon(_iconKey), color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.habit == null ? 'Nuevo hábito' : 'Editar hábito',
                  style: KnotesTheme.fontTitle.copyWith(fontSize: 22),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            decoration: const InputDecoration(
              labelText: '¿Qué hábito quieres construir?',
              hintText: 'Caminar 15 minutos',
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Temática y estilo',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: KnotesTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < habitPalettes.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(habitPalettes[i].category),
                      selected: _selectedCategoryIndex == i,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _selectedCategoryIndex = i;
                            _iconKey = habitPalettes[i].icons.first.$1;
                            _colorValue = habitPalettes[i].colors.first.$1;
                          });
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (iconKey, label) in currentPalette.icons)
                InkWell(
                  borderRadius: BorderRadius.circular(KnotesTheme.radiusSm),
                  onTap: () => setState(() => _iconKey = iconKey),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _iconKey == iconKey
                          ? color.withValues(alpha: 0.18)
                          : KnotesTheme.surfaceContainer.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(KnotesTheme.radiusSm),
                      border: Border.all(
                        color: _iconKey == iconKey ? color : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Tooltip(
                      message: label,
                      child: Icon(
                        getHabitIcon(iconKey),
                        color: _iconKey == iconKey
                            ? color
                            : KnotesTheme.textSecondary,
                        size: 22,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            children: [
              for (final (colorVal, name) in currentPalette.colors)
                HabitColorSwatch(
                  color: KnotesTheme.readable(Color(colorVal)),
                  name: name,
                  selected: _colorValue == colorVal,
                  onTap: () => setState(() => _colorValue = colorVal),
                ),
            ],
          ),
          const SizedBox(height: 16),
          HabitTimeBlockSelector(
            selected: _timeBlock,
            onChanged: (val) => setState(() => _timeBlock = val),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.straighten_rounded),
            title: const Text('Medir una cantidad diaria'),
            subtitle: const Text('Ej. 10 reps, 30 minutos, 5,5 km.'),
            value: _measured,
            onChanged: (on) => setState(() => _measured = on),
          ),
          if (_measured)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _target,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Cada día',
                      hintText: '10',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _unit,
                    maxLength: 20,
                    decoration: const InputDecoration(
                      labelText: 'Unidad',
                      hintText: 'reps',
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 14),
          Text(
            _days.length == 7 ? 'Todos los días' : 'Solo estos días · los demás son descanso y no rompen la racha',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: KnotesTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (day, label) in const [
                (1, 'L'),
                (2, 'M'),
                (3, 'X'),
                (4, 'J'),
                (5, 'V'),
                (6, 'S'),
                (7, 'D'),
              ])
                FilterChip(
                  label: Text(label),
                  tooltip: DateFormat.EEEE('es').dateSymbols.WEEKDAYS[day % 7],
                  showCheckmark: false,
                  selected: _days.contains(day),
                  onSelected: (on) {
                    // A plan needs one day, or the streak has nothing to count.
                    if (!on && _days.length == 1) return;
                    setState(() => on ? _days.add(day) : _days.remove(day));
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.alarm_rounded),
            title: const Text('Recordármelo esos días'),
            subtitle: Text(
              _reminder == null
                  ? 'No te avisa si ya lo marcaste ese día.'
                  : 'A las $_reminder · toca para cambiar la hora',
            ),
            value: _reminder != null,
            onChanged: (on) =>
                on ? _pickReminder() : setState(() => _reminder = null),
          ),
          if (_reminder != null) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _pickReminder,
                icon: const Icon(Icons.schedule_rounded),
                label: Text('Cambiar hora ($_reminder)'),
              ),
            ),
          ],
          if (model.error != null) ...[
            const SizedBox(height: 8),
            Text(model.error!, style: TextStyle(color: KnotesTheme.expenseRed)),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: model.busy
                ? null
                : () async {
                    final saved = await model.saveHabit(
                      _title.text,
                      habit: widget.habit,
                      iconKey: _iconKey,
                      colorValue: _colorValue,
                      timeBlock: _timeBlock,
                      reminderTime: _reminder,
                      dailyTarget: _measured
                          ? parseAmount(_target.text) ?? 0
                          : null,
                      unit: _measured ? _unit.text : null,
                      reminderDays: _days.length == 7
                          ? null
                          : (_days.toList()..sort()).join(),
                    );
                    if (saved && context.mounted) Navigator.pop(context, true);
                  },
            child: const Text('Guardar hábito'),
          ),
        ],
      ),
    );
  }
}
