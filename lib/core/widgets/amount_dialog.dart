import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

typedef AmountEntry = ({double amount, String note});

/// Asks for an amount ("10 reps", "5,5 km") and, optionally, what it was.
Future<AmountEntry?> showAmountDialog(
  BuildContext context, {
  required String title,
  String? unit,
  double? initial,
  bool decimals = false,
  String? noteLabel,
}) => showDialog<AmountEntry>(
  context: context,
  builder: (_) => _AmountDialog(
    title: title,
    unit: unit,
    initial: initial,
    decimals: decimals,
    noteLabel: noteLabel,
  ),
);

/// Accepts "5,5" as well as "5.5": Spanish keyboards type a comma.
double? parseAmount(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

String formatAmount(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toString().replaceAll('.', ',');

class _AmountDialog extends StatefulWidget {
  final String title;
  final String? unit;
  final double? initial;
  final bool decimals;
  final String? noteLabel;
  const _AmountDialog({
    required this.title,
    this.unit,
    this.initial,
    this.decimals = false,
    this.noteLabel,
  });

  @override
  State<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<_AmountDialog> {
  late final _amount = TextEditingController(
    text: widget.initial == null ? '' : formatAmount(widget.initial!),
  );
  final _note = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = parseAmount(_amount.text);
    if (amount == null || amount < 0) return;
    Navigator.pop(context, (amount: amount, note: _note.text.trim()));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _amount,
          autofocus: true,
          keyboardType: TextInputType.numberWithOptions(
            decimal: widget.decimals,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.allow(
              RegExp(widget.decimals ? r'[\d.,]' : r'\d'),
            ),
          ],
          decoration: InputDecoration(
            labelText: 'Cantidad',
            suffixText: widget.unit,
          ),
          onSubmitted: (_) => widget.noteLabel == null ? _submit() : null,
        ),
        if (widget.noteLabel != null)
          TextField(
            controller: _note,
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: widget.noteLabel),
            onSubmitted: (_) => _submit(),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Guardar')),
    ],
  );
}
