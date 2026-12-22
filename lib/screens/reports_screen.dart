// lib/screens/reports_screen.dart
//
// Week and month in one place, plus the 30-day habits read-out. Step back
// through earlier periods with the arrows; the current period is the limit.

import 'package:flutter/material.dart';

import '../models/category.dart';
import '../reports/reports.dart';
import '../state/budget_state.dart';
import '../state/ledger_state.dart';
import '../theme/ledger_theme.dart';
import '../utils/date_format.dart';
import '../widgets/flow_chart.dart';
import '../widgets/ledger_ui.dart';
import 'habits_view.dart';

enum _View { week, month, habits }

class ReportsScreen extends StatefulWidget {
  final LedgerState ledger;
  final BudgetState budget;

  const ReportsScreen({Key? key, required this.ledger, required this.budget})
      : super(key: key);

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  _View _view = _View.week;
  ReportScope _scope = ReportScope.all;
  int _offset = 0; // 0 = current period, -1 = the one before, ...

  void _setView(_View v) => setState(() {
        _view = v;
        _offset = 0;
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextTabs<_View>(
              values: _View.values,
              selected: _view,
              label: (v) {
                switch (v) {
                  case _View.week:
                    return 'Week';
                  case _View.month:
                    return 'Month';
                  case _View.habits:
                    return 'Habits';
                }
              },
              onChanged: _setView,
            ),
          ),
          const Divider(),
          Expanded(
            child: _view == _View.habits
                ? HabitsView(ledger: widget.ledger, budget: widget.budget)
                : AnimatedBuilder(
                    animation: widget.ledger,
                    builder: (context, _) => _period(context),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _period(BuildContext context) {
    final p = context.palette;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final all = widget.ledger.transactions;

    late final DateTime from;
    late final DateTime to;
    late final String title;
    late final List<DayBucket> days;
    late final double income;
    late final double expense;
    late final String Function(int, DateTime) label;

    if (_view == _View.week) {
      final thisWeek = today.subtract(Duration(days: today.weekday - 1));
      from = DateTime(thisWeek.year, thisWeek.month, thisWeek.day + 7 * _offset);
      to = DateTime(from.year, from.month, from.day + 6);
      final r = getWeeklyReport(all, from, scope: _scope);
      days = r.days;
      income = r.totalIncome;
      expense = r.totalExpense;
      title = _offset == 0
          ? 'This week'
          : _offset == -1
              ? 'Last week'
              : '${from.day} ${_month3(from)} – ${to.day} ${_month3(to)}';
      label = (_, d) => weekdayInitials[d.weekday - 1];
    } else {
      from = DateTime(today.year, today.month + _offset, 1);
      to = DateTime(from.year, from.month + 1, 0);
      final r = getMonthlyReport(all, from.year, from.month, scope: _scope);
      days = r.days;
      income = r.totalIncome;
      expense = r.totalExpense;
      title = _offset == 0 ? 'This month' : formatMonthYear(from);
      label = (i, d) =>
          (d.day == 1 || d.day % 7 == 0) ? '${d.day}' : '';
    }

    final net = income - expense;
    final inScope = all.where((t) => _inScope(t.dateTime)).toList();
    final spending = getCategoryBreakdown(inScope, from, to)
        .where((c) => c.expense > 0)
        .toList()
      ..sort((a, b) => b.expense.compareTo(a.expense));
    final elapsed = to.isAfter(today) ? today.difference(from).inDays + 1 : null;

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 2),
                    Text(
                      elapsed == null
                          ? '${formatDayMedium(from)} to ${formatDayMedium(to)}'
                          : 'Day $elapsed of ${to.difference(from).inDays + 1}',
                      style: TextStyle(fontSize: 13, color: p.inkMuted),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: _view == _View.week ? 'Previous week' : 'Previous month',
                onPressed: () => setState(() => _offset--),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: _view == _View.week ? 'Next week' : 'Next month',
                onPressed: _offset < 0 ? () => setState(() => _offset++) : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: TextTabs<ReportScope>(
            values: ReportScope.values,
            selected: _scope,
            label: (s) {
              switch (s) {
                case ReportScope.all:
                  return 'Every day';
                case ReportScope.weekdaysOnly:
                  return 'Weekdays';
                case ReportScope.weekendsOnly:
                  return 'Weekends';
              }
            },
            onChanged: (s) => setState(() => _scope = s),
          ),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _Total(label: 'In', amount: income, color: p.income)),
              Expanded(child: _Total(label: 'Out', amount: expense)),
              Expanded(
                child: _Total(
                  label: 'Net',
                  amount: net.abs(),
                  sign: net < 0 ? '−' : (net > 0 ? '+' : ''),
                  color: net < 0 ? p.danger : null,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FlowChart(days: days, label: label, highlight: today),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(
            children: [
              _Key(color: p.income, label: 'In'),
              const SizedBox(width: 16),
              _Key(color: p.ink, label: 'Out'),
            ],
          ),
        ),
        const SectionLabel('Where it went'),
        const Divider(),
        if (spending.isEmpty)
          const EmptyNote(title: 'No spending in this period.')
        else
          for (final c in spending)
            _CategoryLine(
              label: Categories.labelOf(c.categoryId),
              amount: c.expense,
              share: expense > 0 ? c.expense / expense : 0,
            ),
      ],
    );
  }

  bool _inScope(DateTime d) {
    final weekend =
        d.weekday == DateTime.saturday || d.weekday == DateTime.sunday;
    switch (_scope) {
      case ReportScope.all:
        return true;
      case ReportScope.weekdaysOnly:
        return !weekend;
      case ReportScope.weekendsOnly:
        return weekend;
    }
  }

  static String _month3(DateTime d) => formatMonthYear(d).substring(0, 3);
}

class _Total extends StatelessWidget {
  final String label;
  final double amount;
  final String sign;
  final Color? color;

  const _Total({
    required this.label,
    required this.amount,
    this.sign = '',
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: eyebrow(context)),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Money(
              amount,
              sign: sign,
              color: color ?? context.palette.ink,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w500,
                letterSpacing: -0.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  final Color color;
  final String label;
  const _Key({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, color: color),
        const SizedBox(width: 6),
        Text(label,
            style: TextStyle(fontSize: 12, color: context.palette.inkMuted)),
      ],
    );
  }
}

class _CategoryLine extends StatelessWidget {
  final String label;
  final double amount;
  final double share;

  const _CategoryLine({
    required this.label,
    required this.amount,
    required this.share,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w500)),
              ),
              Text(
                '${(share * 100).round()}%',
                style: TextStyle(
                    fontSize: 13, color: p.inkMuted, fontFeatures: tabular),
              ),
              const SizedBox(width: 16),
              Money(amount,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 10),
          Meter(value: share, height: 3),
        ],
      ),
    );
  }
}
