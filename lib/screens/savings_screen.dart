// lib/screens/savings_screen.dart
//
// A monthly savings target and the money put towards it.

import 'package:flutter/material.dart';

import '../reports/savings.dart';
import '../theme/ledger_theme.dart';
import '../utils/currency_format.dart';
import '../utils/date_format.dart';
import '../widgets/ledger_ui.dart';

class SavingsScreen extends StatelessWidget {
  final SavingsGoal savings;

  const SavingsScreen({Key? key, required this.savings}) : super(key: key);

  Future<void> _setTarget(BuildContext context) async {
    final amount = await showLedgerSheet<double>(
      context,
      title: 'Monthly target',
      builder: (_) => _AmountForm(
        initial: savings.monthlyTarget > 0 ? savings.monthlyTarget : null,
        allowZero: true,
        help: 'Set to 0 to go without a target.',
      ),
    );
    if (amount != null) await savings.setMonthlyTarget(amount);
  }

  Future<void> _add(BuildContext context) async {
    final result = await showLedgerSheet<_Contribution>(
      context,
      title: 'Put money aside',
      builder: (_) => const _ContributionForm(),
    );
    if (result != null) {
      await savings.addContribution(result.amount, note: result.note);
    }
  }

  Future<void> _remove(BuildContext context, int index) async {
    final c = savings.contributions[index];
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove this saving?'),
        content: Text(
          'GH₵ ${formatAmount(c.amount)} from ${formatDayMedium(c.dateTime)} '
          'comes off your totals.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep'),
          ),
          TextButton(
            style: TextButton.styleFrom(
                foregroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok == true) await savings.removeContribution(index);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Savings'),
        actions: [
          TextButton(
            onPressed: () => _setTarget(context),
            child: const Text('Target'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: AnimatedBuilder(
        animation: savings,
        builder: (context, _) {
          final target = savings.monthlyTarget;
          final saved = savings.savedThisMonth;
          final remaining = target - saved;
          final items = savings.contributions;

          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Saved this month',
                        style: TextStyle(fontSize: 14, color: p.inkMuted)),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Money(
                        saved,
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -1.4,
                          height: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (target > 0) ...[
                      Meter(
                        value: savings.thisMonthProgress,
                        color: p.income,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${(savings.thisMonthProgress * 100).round()}% '
                              'of GH₵ ${formatAmount(target)}',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: p.inkMuted,
                                  fontFeatures: tabular),
                            ),
                          ),
                          Text(
                            remaining > 0
                                ? 'GH₵ ${formatAmount(remaining)} to go'
                                : 'Target reached',
                            style: TextStyle(
                              fontSize: 13,
                              fontFeatures: tabular,
                              color: remaining > 0 ? p.inkMuted : p.income,
                              fontWeight: remaining > 0
                                  ? FontWeight.w400
                                  : FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ] else
                      Text(
                        'No monthly target. Set one with Target above.',
                        style: TextStyle(fontSize: 13, color: p.inkMuted),
                      ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () => _add(context),
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(50)),
                      child: const Text('Put money aside'),
                    ),
                  ],
                ),
              ),
              SectionLabel(
                'History',
                trailing: items.isEmpty
                    ? null
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('ALL TIME  ', style: eyebrow(context)),
                          Money(
                            savings.totalSaved,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
              ),
              const Divider(),
              if (items.isEmpty)
                const EmptyNote(
                  title: 'Nothing put aside yet.',
                  body: 'Each time you move money into savings, record it '
                      'here so the month adds up.',
                )
              else
                for (var i = items.length - 1; i >= 0; i--)
                  _SavingLine(
                    contribution: items[i],
                    onRemove: () => _remove(context, i),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _SavingLine extends StatelessWidget {
  final SavingsContribution contribution;
  final VoidCallback onRemove;

  const _SavingLine({required this.contribution, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final note = contribution.note;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 4, 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note != null && note.isNotEmpty
                      ? note
                      : formatDayMedium(contribution.dateTime),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w500),
                ),
                if (note != null && note.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(formatDayMedium(contribution.dateTime),
                      style: TextStyle(fontSize: 13, color: p.inkMuted)),
                ],
              ],
            ),
          ),
          Money(
            contribution.amount,
            sign: '+',
            color: p.income,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
          IconButton(
            tooltip: 'Remove',
            iconSize: 18,
            color: p.inkFaint,
            onPressed: onRemove,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
}

class _AmountForm extends StatefulWidget {
  final double? initial;
  final bool allowZero;
  final String? help;

  const _AmountForm({this.initial, this.allowZero = false, this.help});

  @override
  State<_AmountForm> createState() => _AmountFormState();
}

class _AmountFormState extends State<_AmountForm> {
  late final _amount = TextEditingController(
    text: widget.initial == null ? '' : widget.initial!.toStringAsFixed(2),
  );
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    final amount = parseAmount(_amount.text.isEmpty && widget.allowZero
        ? '0'
        : _amount.text);
    if (amount == null || amount < 0 || (!widget.allowZero && amount == 0)) {
      setState(() => _error = 'Enter an amount');
      return;
    }
    Navigator.of(context).pop(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmountField(
          controller: _amount,
          errorText: _error,
          onSubmitted: (_) => _save(),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        if (widget.help != null) ...[
          const SizedBox(height: 8),
          Text(widget.help!,
              style:
                  TextStyle(fontSize: 13, color: context.palette.inkMuted)),
        ],
        const SizedBox(height: 24),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}

class _Contribution {
  final double amount;
  final String? note;
  const _Contribution(this.amount, this.note);
}

class _ContributionForm extends StatefulWidget {
  const _ContributionForm();

  @override
  State<_ContributionForm> createState() => _ContributionFormState();
}

class _ContributionFormState extends State<_ContributionForm> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final amount = parseAmount(_amount.text);
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter an amount above zero');
      return;
    }
    final note = _note.text.trim();
    Navigator.of(context).pop(_Contribution(amount, note.isEmpty ? null : note));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmountField(
          controller: _amount,
          errorText: _error,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _note,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Note',
            hintText: 'Susu, MoMo savings, end of month',
          ),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
