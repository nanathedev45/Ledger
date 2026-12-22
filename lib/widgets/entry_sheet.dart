// lib/widgets/entry_sheet.dart
//
// The sheet for logging money in or out. Direction can be flipped inside the
// sheet, so a wrong tap on Home costs nothing.

import 'package:flutter/material.dart';

import '../models/category.dart';
import '../models/transaction.dart';
import '../theme/ledger_theme.dart';
import 'ledger_ui.dart';

class EntryResult {
  final TransactionType type;
  final double amount;
  final String? note;
  final String categoryId;

  const EntryResult(this.type, this.amount, this.note, this.categoryId);
}

Future<EntryResult?> showEntrySheet(
  BuildContext context, {
  required TransactionType type,
}) {
  return showModalBottomSheet<EntryResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _EntrySheet(initialType: type),
  );
}

class _EntrySheet extends StatefulWidget {
  final TransactionType initialType;
  const _EntrySheet({required this.initialType});

  @override
  State<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<_EntrySheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late TransactionType _type = widget.initialType;
  late String _categoryId = _presets.first.id;
  String? _error;

  bool get _isIncome => _type == TransactionType.income;
  List<Category> get _presets => Categories.presetsFor(isIncome: _isIncome);

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _setType(TransactionType type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      _categoryId = _presets.first.id;
    });
  }

  void _save() {
    final amount = parseAmount(_amount.text);
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter an amount above zero');
      return;
    }
    final note = _note.text.trim();
    Navigator.of(context).pop(
      EntryResult(_type, amount, note.isEmpty ? null : note, _categoryId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            TextTabs<TransactionType>(
              values: const [TransactionType.expense, TransactionType.income],
              selected: _type,
              label: (t) =>
                  t == TransactionType.income ? 'Money in' : 'Money out',
              onChanged: _setType,
            ),
            const SizedBox(height: 24),
            AmountField(
              controller: _amount,
              errorText: _error,
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            const SizedBox(height: 24),
            Text('CATEGORY', style: eyebrow(context)),
            const SizedBox(height: 10),
            ChoiceWrap<String>(
              values: _presets.map((c) => c.id).toList(),
              selected: _categoryId,
              label: Categories.labelOf,
              onChanged: (id) => setState(() => _categoryId = id),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'Note',
                hintText: _isIncome
                    ? 'Allowance, stipend, a friend paying back'
                    : 'Lunch, trotro fare, data bundle',
              ),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _save,
              child: Text(_isIncome ? 'Record money in' : 'Record money out'),
            ),
            const SizedBox(height: 4),
            Text(
              'Saved with the current time.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: p.inkFaint),
            ),
          ],
        ),
      ),
    );
  }
}
