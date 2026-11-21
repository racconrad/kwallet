import 'package:knotes/core/models/currency_conversion.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/core/widgets/finance_widgets.dart';
import 'package:knotes/core/widgets/full_screen_route.dart';
import 'package:knotes/core/widgets/pet_visual_toast.dart';
import 'package:knotes/core/widgets/undo_snack.dart';
import 'package:knotes/features/bodega/models/quick_expense.dart';
import 'package:knotes/features/bodega/view_models/home_view_model.dart';
import 'package:knotes/core/widgets/menu_label.dart';
import 'package:knotes/core/theme/account_visuals.dart';
import 'package:knotes/core/theme/category_visuals.dart';

class QuickExpensesSheet extends StatefulWidget {
  final HomeViewModel controller;

  const QuickExpensesSheet({super.key, required this.controller});

  @override
  State<QuickExpensesSheet> createState() => _QuickExpensesSheetState();
}

class _QuickExpensesSheetState extends State<QuickExpensesSheet> {
  HomeViewModel get _controller => widget.controller;
  bool _busy = false;

  IconData _iconFor(String key) => switch (key) {
    'food' => Icons.restaurant_rounded,
    'coffee' => Icons.coffee_rounded,
    'transport' => Icons.directions_bus_rounded,
    'potion' => Icons.water_drop_rounded,
    'game' => Icons.sports_esports_rounded,
    'gift' => Icons.card_giftcard_rounded,
    'home' => Icons.home_rounded,
    _ => Icons.flash_on_rounded,
  };

  Future<void> _execute(QuickExpense qe) async {
    if (_busy) return;
    _busy = true;
    HapticFeedback.lightImpact();
    final record = await _controller.logQuickExpense(
      title: qe.title,
      amount: qe.amount,
      categoryId: qe.categoryId,
      accountId: qe.accountId,
    );
    if (record == null) _busy = false;

    if (record != null && mounted) {
      Navigator.pop(context);
      final currency =
          _controller.accounts
              .where((a) => a.id == qe.accountId)
              .firstOrNull
              ?.currency ??
          _controller.currency;
      PetVisualToast.show(
        context,
        type: PetVisualToastType.expense,
        badgeValue: '-${KnotesTheme.formatCurrency(qe.amount, currency)}',
      );
      showUndoSnack(
        context,
        message:
            '${qe.title} (${KnotesTheme.formatCurrency(qe.amount, currency)}) registrado',
        onUndo: () => _controller.voidMovement(record),
      );
    }
  }

  void _openEditor([QuickExpense? item]) {
    final titleController = TextEditingController(text: item?.title ?? '');
    final amountController = TextEditingController(
      text: item?.amount.toString() ?? '',
    );
    String categoryId =
        item?.categoryId ??
        _controller.categories.values.firstOrNull?.id ??
        'cat_other';
    String? accountId = item?.accountId;
    String iconKey = item?.iconKey ?? 'bolt';

    showFullScreen<void>(
      context,
      (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => SheetBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                item == null ? 'Nuevo gasto rápido' : 'Editar gasto rápido',
                style: KnotesTheme.fontTitle.copyWith(fontSize: 22),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Nombre / Título'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Monto',
                  prefixText:
                      '${CurrencyConversion.symbol(_controller.currency)} ',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                borderRadius: dropdownRadius,
                isExpanded: true,
                icon: const Icon(Icons.expand_more_rounded),
                initialValue: categoryId,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: [
                  for (final cat in _controller.categories.values)
                    DropdownMenuItem(
                      value: cat.id,
                      child: MenuLabel(cat.iconData, cat.name),
                    ),
                ],
                onChanged: (val) =>
                    setDialogState(() => categoryId = val ?? categoryId),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                borderRadius: dropdownRadius,
                isExpanded: true,
                icon: const Icon(Icons.expand_more_rounded),
                initialValue: accountId,
                decoration: const InputDecoration(
                  labelText: 'Cuenta a debitar',
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: MenuLabel(
                      Icons.star_outline_rounded,
                      'Cuenta principal',
                    ),
                  ),
                  for (final acc in _controller.accounts)
                    DropdownMenuItem(
                      value: acc.id,
                      child: MenuLabel(
                        acc.iconData,
                        acc.name,
                        color: acc.displayColor,
                      ),
                    ),
                ],
                onChanged: (val) => setDialogState(() => accountId = val),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (item != null)
                    TextButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await _controller.deleteQuickExpense(item.id);
                        if (mounted) setState(() {});
                      },
                      child: Text(
                        'Eliminar',
                        style: TextStyle(color: KnotesTheme.expenseRed),
                      ),
                    ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: () async {
                      final amt = double.tryParse(amountController.text) ?? 0.0;
                      final title = titleController.text.trim();
                      if (title.isEmpty || amt <= 0) return;
                      Navigator.pop(ctx);
                      await _controller.saveQuickExpense(
                        QuickExpense(
                          id: item?.id ?? const Uuid().v4(),
                          title: title,
                          amount: amt,
                          categoryId: categoryId,
                          accountId: accountId,
                          iconKey: iconKey,
                          createdAt: item?.createdAt ?? DateTime.now(),
                        ),
                      );
                      if (mounted) setState(() {});
                    },
                    child: const Text('Guardar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _controller.quickExpenses;

    return SheetBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.flash_on_rounded, color: KnotesTheme.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Gastos rápidos',
                  style: KnotesTheme.fontTitle.copyWith(fontSize: 20),
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Añadir gasto rápido',
                onPressed: () => _openEditor(),
                icon: const Icon(Icons.add_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'No hay gastos rápidos configurados.',
                  style: TextStyle(color: KnotesTheme.textSecondary),
                ),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in list)
                  InputChip(
                    avatar: Icon(_iconFor(item.iconKey), size: 16),
                    label: Text(
                      '${item.title} (${KnotesTheme.formatCurrency(item.amount, _controller.currency)})',
                    ),
                    onPressed: () => _execute(item),
                    onDeleted: () => _openEditor(item),
                    deleteIcon: const Icon(Icons.edit_outlined, size: 14),
                    deleteButtonTooltipMessage: 'Editar',
                  ),
              ],
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
