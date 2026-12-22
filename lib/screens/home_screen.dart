// lib/screens/home_screen.dart
//
// One day at a time. Step with the arrows, swipe across the balance, or tap
// the date to open the calendar. The balance compares 00:00 with the end of
// the day; the list below holds only that day's entries.

import 'dart:async';

import 'package:flutter/material.dart';

import '../models/transaction.dart';
import '../reports/reports.dart';
import '../reports/savings.dart';
import '../state/budget_state.dart';
import '../state/ledger_state.dart';
import '../theme/ledger_theme.dart';
import '../utils/date_format.dart';
import '../widgets/balance_card.dart';
import '../widgets/day_picker_sheet.dart';
import '../widgets/entry_sheet.dart';
import '../widgets/ledger_ui.dart';
import '../widgets/transaction_tile.dart';

enum _Filter { all, income, expense }

class HomeScreen extends StatefulWidget {
  final LedgerState ledger;
  final BudgetState budget;
  final SavingsGoal savings;

  const HomeScreen({
    Key? key,
    required this.ledger,
    required this.budget,
    required this.savings,
  }) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _day = startOfDay(DateTime.now());
  _Filter _filter = _Filter.all;
  Timer? _midnight;

  LedgerState get _ledger => widget.ledger;

  @override
  void initState() {
    super.initState();
    _scheduleMidnightRollover();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    super.dispose();
  }

  /// If the app stays open past midnight, "today" moves on with the clock.
  void _scheduleMidnightRollover() {
    _midnight?.cancel();
    final now = DateTime.now();
    final next = startOfNextDay(now);
    _midnight = Timer(next.difference(now) + const Duration(seconds: 1), () {
      if (!mounted) return;
      final previousDay = startOfDay(now);
      setState(() {
        if (_day == previousDay) _day = startOfDay(DateTime.now());
      });
      _scheduleMidnightRollover();
    });
  }

  DateTime get _today => startOfDay(DateTime.now());
  bool get _isToday => _day == _today;

  void _goTo(DateTime day) {
    var target = startOfDay(day);
    if (target.isAfter(_today)) target = _today;
    if (target != _day) setState(() => _day = target);
  }

  void _shiftDay(int days) =>
      _goTo(DateTime(_day.year, _day.month, _day.day + days));

  Future<void> _openCalendar() async {
    final picked = await showDayPickerSheet(
      context,
      selected: _day,
      netByDay: netByDay(_ledger.transactions),
    );
    if (picked != null) _goTo(picked);
  }

  Future<void> _record(TransactionType type) async {
    final result = await showEntrySheet(context, type: type);
    if (result == null) return;
    await _ledger.addTransaction(result.type, result.amount,
        source: result.note, categoryId: result.categoryId);
    if (!mounted) return;
    // New entries are stamped "now", so bring today into view.
    if (!_isToday) {
      _goTo(_today);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved to today')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AnimatedBuilder(
          animation: _ledger,
          builder: (context, _) {
            final all = transactionsOn(_ledger.transactions, _day);
            final income = all.where((t) => t.isIncome).length;
            final shown = all.where((t) {
              switch (_filter) {
                case _Filter.all:
                  return true;
                case _Filter.income:
                  return t.isIncome;
                case _Filter.expense:
                  return !t.isIncome;
              }
            }).toList(growable: false);
            final balance = getDayBalance(_ledger.transactions, _day);

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: GestureDetector(
                    // Swipe right for the previous day, left for the next.
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragEnd: (details) {
                      final v = details.primaryVelocity ?? 0;
                      if (v > 250) _shiftDay(-1);
                      if (v < -250) _shiftDay(1);
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _DayHeader(
                          day: _day,
                          isToday: _isToday,
                          onPrevious: () => _shiftDay(-1),
                          onNext: _isToday ? null : () => _shiftDay(1),
                          onPick: _openCalendar,
                          onToday: () => _goTo(_today),
                        ),
                        const SizedBox(height: 20),
                        BalanceCard(day: balance, isToday: _isToday),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: () => _record(TransactionType.expense),
                            child: const Text('Money out'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _record(TransactionType.income),
                            child: const Text('Money in'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: TextTabs<_Filter>(
                      values: _Filter.values,
                      selected: _filter,
                      label: (f) {
                        switch (f) {
                          case _Filter.all:
                            return 'All  ${all.length}';
                          case _Filter.income:
                            return 'In  $income';
                          case _Filter.expense:
                            return 'Out  ${all.length - income}';
                        }
                      },
                      onChanged: (f) => setState(() => _filter = f),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: Divider()),
                if (shown.isEmpty)
                  SliverToBoxAdapter(child: _empty(all.isEmpty))
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) {
                        if (i.isOdd) {
                          return Divider(indent: 72, color: p.rule);
                        }
                        final t = shown[i ~/ 2];
                        return TransactionTile(
                          key: ValueKey(t.id),
                          transaction: t,
                          timeOnly: true,
                        );
                      },
                      childCount: shown.length * 2 - 1,
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _empty(bool dayIsEmpty) {
    if (!dayIsEmpty) {
      return EmptyNote(
        title: _filter == _Filter.income
            ? 'Nothing came in.'
            : 'Nothing went out.',
      );
    }
    return _isToday
        ? const EmptyNote(
            title: 'Nothing recorded today.',
            body: 'Use Money out or Money in above to start the page.',
          )
        : const EmptyNote(title: 'No entries on this day.');
  }
}

class _DayHeader extends StatelessWidget {
  final DateTime day;
  final bool isToday;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onPick;
  final VoidCallback onToday;

  const _DayHeader({
    required this.day,
    required this.isToday,
    required this.onPrevious,
    required this.onNext,
    required this.onPick,
    required this.onToday,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Tooltip(
              message: 'Pick a day',
              child: InkWell(
                onTap: onPick,
                borderRadius: BorderRadius.circular(8),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 140),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, if (current != null) current],
                  ),
                  child: Column(
                    key: ValueKey(day),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          relativeDayLabel(day, DateTime.now()),
                          maxLines: 1,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontSize: 28,
                            letterSpacing: -0.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatDayMedium(day),
                        style: TextStyle(fontSize: 14, color: p.inkMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (!isToday)
            TextButton(
              onPressed: onToday,
              style: TextButton.styleFrom(
                foregroundColor: p.inkMuted,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 40),
              ),
              child: const Text('Jump to today'),
            ),
          IconButton(
            tooltip: 'Previous day',
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left),
          ),
          IconButton(
            tooltip: isToday ? 'Already on today' : 'Next day',
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}
