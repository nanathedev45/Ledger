// lib/screens/budget_screen.dart
//
// Monthly limits per category, measured against this month's spending.

import 'package:flutter/material.dart';

import '../models/category.dart';
import '../reports/reports.dart';
import '../state/budget_state.dart';
import '../state/ledger_state.dart';
import '../theme/ledger_theme.dart';
import '../utils/currency_format.dart';
import '../utils/date_format.dart';
import '../widgets/ledger_ui.dart';

class BudgetScreen extends StatelessWidget {
  final LedgerState ledger;
  final BudgetState budget;

  const BudgetScreen({Key? key, required this.ledger, required this.budget})
      : super(key: key);

  Future<void> _add(BuildContext context) async {
    final used = budget.limits.keys.toSet();
    final available =
        Categories.expensePresets.where((c) => !used.contains(c.id)).toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Every category already has a budget')),
      );
      return;
    }
    final result = await showLedgerSheet<_LimitResult>(
      context,
      title: 'New budget',
      builder: (_) => _LimitForm(categories: available),
    );
    if (result != null && result.amount != null) {
      await budget.setLimit(result.categoryId, result.amount!);
    }
  }

  Future<void> _edit(BuildContext context, String id, double limit) async {
    final result = await showLedgerSheet<_LimitResult>(
      context,
      title: '${Categories.labelOf(id)} budget',
      builder: (_) => _LimitForm(
        categories: [Categories.byId(id) ?? Categories.otherExpense],
        initial: limit,
        canRemove: true,
      ),
    );
    if (result == null) return;
    if (result.amount == null) {
      await budget.clearLimit(id);
    } else {
      await budget.setLimit(id, result.amount!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Budget'),
        actions: [
          IconButton(
            tooltip: 'Add budget',
            onPressed: () => _add(context),
            icon: const Icon(Icons.add),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: AnimatedBuilder(
        animation: Listenable.merge([ledger, budget]),
        builder: (context, _) {
          final now = DateTime.now();
          final breakdown = getCategoryBreakdown(
            ledger.transactions,
            DateTime(now.year, now.month, 1),
            DateTime(now.year, now.month, now.day),
          );
          final spentBy = <String, double>{};
          for (final c in breakdown) {
            if (c.categoryId != null && c.expense > 0) {
              spentBy[c.categoryId!] = c.expense;
            }
          }

          final limits = budget.limits;
          if (limits.isEmpty) {
            return ListView(
              children: [
                const EmptyNote(
                  title: 'No budgets yet.',
                  body: 'Give a category a monthly limit and this page shows '
                      'how much of it is left.',
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton(
                      onPressed: () => _add(context),
                      child: const Text('Set a budget'),
                    ),
                  ),
                ),
              ],
            );
          }

          final entries = limits.entries.toList()
            ..sort((a, b) {
              final ra = (spentBy[a.key] ?? 0) / a.value;
              final rb = (spentBy[b.key] ?? 0) / b.value;
              return rb.compareTo(ra);
            });
          final totalLimit = limits.values.fold(0.0, (a, b) => a + b);
          final totalSpent =
              entries.fold(0.0, (a, e) => a + (spentBy[e.key] ?? 0));
          final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
          final daysLeft = daysInMonth - now.day + 1;

          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              _Summary(
                month: formatMonthYear(now),
                spent: totalSpent,
                limit: totalLimit,
                daysLeft: daysLeft,
              ),
              const SectionLabel('By category'),
              const Divider(),
              for (final e in entries)
                _BudgetLine(
                  label: Categories.labelOf(e.key),
                  spent: spentBy[e.key] ?? 0,
                  limit: e.value,
                  onTap: () => _edit(context, e.key, e.value),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  final String month;
  final double spent;
  final double limit;
  final int daysLeft;

  const _Summary({
    required this.month,
    required this.spent,
    required this.limit,
    required this.daysLeft,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final left = limit - spent;
    final over = left < 0;
    final perDay = over ? 0.0 : left / daysLeft;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(month, style: TextStyle(fontSize: 14, color: p.inkMuted)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Money(
              left.abs(),
              sign: over ? '−' : '',
              color: over ? p.danger : p.ink,
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w500,
                letterSpacing: -1.4,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            over ? 'over budget this month' : 'left to spend this month',
            style: TextStyle(fontSize: 14, color: p.inkMuted),
          ),
          const SizedBox(height: 18),
          Meter(
            value: limit > 0 ? spent / limit : 0,
            color: over ? p.danger : p.ink,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'GH₵ ${formatAmount(spent)} of ${formatAmount(limit)}',
                  style: TextStyle(
                      fontSize: 13, color: p.inkMuted, fontFeatures: tabular),
                ),
              ),
              Text(
                over
                    ? '$daysLeft ${daysLeft == 1 ? 'day' : 'days'} left'
                    : 'GH₵ ${formatAmount(perDay)} a day for $daysLeft '
                        '${daysLeft == 1 ? 'day' : 'days'}',
                style: TextStyle(
                    fontSize: 13, color: p.inkMuted, fontFeatures: tabular),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BudgetLine extends StatelessWidget {
  final String label;
  final double spent;
  final double limit;
  final VoidCallback onTap;

  const _BudgetLine({
    required this.label,
    required this.spent,
    required this.limit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ratio = limit > 0 ? spent / limit : 0.0;
    final over = spent > limit;
    final left = limit - spent;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.rule)),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(label,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w500)),
                ),
                Money(
                  spent,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w500),
                ),
                Text(
                  ' / ${formatAmount(limit)}',
                  style: TextStyle(
                      fontSize: 13, color: p.inkMuted, fontFeatures: tabular),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Meter(value: ratio, height: 3, color: over ? p.danger : p.ink),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                over
                    ? 'Over by GH₵ ${formatAmount(-left)}'
                    : 'GH₵ ${formatAmount(left)} left',
                style: TextStyle(
                  fontSize: 13,
                  color: over ? p.danger : p.inkMuted,
                  fontFeatures: tabular,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// amount == null means "remove this budget".
class _LimitResult {
  final String categoryId;
  final double? amount;
  const _LimitResult(this.categoryId, this.amount);
}

class _LimitForm extends StatefulWidget {
  final List<Category> categories;
  final double? initial;
  final bool canRemove;

  const _LimitForm({
    required this.categories,
    this.initial,
    this.canRemove = false,
  });

  @override
  State<_LimitForm> createState() => _LimitFormState();
}

class _LimitFormState extends State<_LimitForm> {
  late final _amount = TextEditingController(
    text: widget.initial == null ? '' : widget.initial!.toStringAsFixed(2),
  );
  late String _categoryId = widget.categories.first.id;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    final amount = parseAmount(_amount.text);
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter a monthly limit above zero');
      return;
    }
    Navigator.of(context).pop(_LimitResult(_categoryId, amount));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.categories.length > 1) ...[
          Text('CATEGORY', style: eyebrow(context)),
          const SizedBox(height: 10),
          ChoiceWrap<String>(
            values: widget.categories.map((c) => c.id).toList(),
            selected: _categoryId,
            label: Categories.labelOf,
            onChanged: (id) => setState(() => _categoryId = id),
          ),
          const SizedBox(height: 24),
        ],
        Text('MONTHLY LIMIT', style: eyebrow(context)),
        const SizedBox(height: 8),
        AmountField(
          controller: _amount,
          errorText: _error,
          onSubmitted: (_) => _save(),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: _save, child: const Text('Save')),
        if (widget.canRemove) ...[
          const SizedBox(height: 8),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: p.danger),
            onPressed: () =>
                Navigator.of(context).pop(_LimitResult(_categoryId, null)),
            child: const Text('Remove budget'),
          ),
        ],
      ],
    );
  }
}
