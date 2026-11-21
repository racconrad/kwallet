import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/core/widgets/finance_widgets.dart';
import 'package:knotes/core/widgets/pet_visual_toast.dart';
import 'package:knotes/core/widgets/undo_snack.dart';
import 'package:knotes/features/bodega/view_models/home_view_model.dart';

class QuickExpenseShortcuts extends StatefulWidget {
  final HomeViewModel controller;

  const QuickExpenseShortcuts({super.key, required this.controller});

  @override
  State<QuickExpenseShortcuts> createState() => _QuickExpenseShortcutsState();
}

class _QuickExpenseShortcutsState extends State<QuickExpenseShortcuts> {
  // Chips stay disabled briefly after a tap so a double press logs one expense.
  static const _cooldown = Duration(milliseconds: 1500);
  bool _locked = false;
  Timer? _unlock;

  HomeViewModel get controller => widget.controller;

  @override
  void dispose() {
    _unlock?.cancel();
    super.dispose();
  }

  Future<void> _trigger(
    BuildContext context, {
    required String title,
    required double amount,
    required String categoryId,
    String? accountId,
  }) async {
    if (_locked) return;
    setState(() => _locked = true);
    _unlock = Timer(_cooldown, () {
      if (mounted) setState(() => _locked = false);
    });
    HapticFeedback.lightImpact();
    final record = await controller.logQuickExpense(
      title: title,
      amount: amount,
      categoryId: categoryId,
      accountId: accountId,
    );

    if (record != null && context.mounted) {
      final currency =
          controller.accounts.firstOrNull?.currency ?? controller.currency;
      PetVisualToast.show(
        context,
        type: PetVisualToastType.expense,
        badgeValue: '-${KnotesTheme.formatCurrency(amount, currency)}',
      );
      showUndoSnack(
        context,
        message:
            '$title (${KnotesTheme.formatCurrency(amount, currency)}) registrado',
        onUndo: () => controller.voidMovement(record),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final shortcuts = controller.quickExpenses;
    if (controller.accounts.isEmpty || shortcuts.isEmpty) {
      return const SizedBox.shrink();
    }

    final currency =
        controller.accounts.firstOrNull?.currency ?? controller.currency;

    return LedgerPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.flash_on_rounded, size: 18, color: KnotesTheme.accent),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Gastos rápidos (1 toque)',
                  overflow: TextOverflow.ellipsis,
                  style: KnotesTheme.fontTitle.copyWith(fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in shortcuts) ...[
                  ActionChip(
                    avatar: Icon(
                      Icons.bolt_rounded,
                      size: 15,
                      color: KnotesTheme.accent,
                    ),
                    label: Text(
                      '${item.title} (${KnotesTheme.formatCurrency(item.amount, currency)})',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: KnotesTheme.textPrimary,
                      ),
                    ),
                    backgroundColor: KnotesTheme.surfaceContainer.withValues(
                      alpha: 0.7,
                    ),
                    side: BorderSide(
                      color: KnotesTheme.border.withValues(alpha: 0.35),
                    ),
                    onPressed: _locked
                        ? null
                        : () => _trigger(
                            context,
                            title: item.title,
                            amount: item.amount,
                            categoryId: item.categoryId,
                            accountId: item.accountId,
                          ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
