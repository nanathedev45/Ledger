// lib/widgets/balance_card.dart
//
// The day's balance, set like the top of a ledger page:
//
//   Balance now                                    (eye)
//   GH₵ 70.00
//   −GH₵ 30.00 (−30.0%) since 00:00
//   ───────────────────────────────────────────────
//   OPENED          IN              OUT
//   GH₵ 100.00      GH₵ 0.00        GH₵ 30.00
//
// Amounts start hidden; the eye shows them all at once.

import 'package:flutter/material.dart';

import '../reports/reports.dart';
import '../theme/ledger_theme.dart';
import '../utils/currency_format.dart';
import 'ledger_ui.dart';

class BalanceCard extends StatefulWidget {
  final DayBalance day;
  final bool isToday;

  const BalanceCard({Key? key, required this.day, required this.isToday})
      : super(key: key);

  @override
  State<BalanceCard> createState() => _BalanceCardState();
}

class _BalanceCardState extends State<BalanceCard> {
  bool _obscured = true;

  String _changeText(DayBalance day) {
    final change = day.change;
    if (change == 0) return 'No change since 00:00';
    if (_obscured) return 'GH₵ •••• since 00:00';
    final sign = change > 0 ? '+' : '−';
    final pct = day.changePercent;
    final pctText = pct == null
        ? ''
        : ' (${pct >= 0 ? '+' : '−'}${pct.abs().toStringAsFixed(1)}%)';
    return '${sign}GH₵ ${formatAmount(change.abs())}$pctText since 00:00';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final day = widget.day;
    final closing = day.closing;
    final change = day.change;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.isToday ? 'Balance now' : 'Balance at 23:59',
                  style: TextStyle(fontSize: 14, color: p.inkMuted),
                ),
              ),
              SizedBox(
                width: 40,
                height: 32,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  tooltip: _obscured ? 'Show amounts' : 'Hide amounts',
                  iconSize: 20,
                  color: p.inkMuted,
                  icon: Icon(_obscured
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscured = !_obscured),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Money(
              closing.abs(),
              sign: closing < 0 ? '−' : '',
              masked: _obscured,
              style: TextStyle(
                fontSize: 46,
                height: 1.1,
                fontWeight: FontWeight.w500,
                letterSpacing: -1.6,
                color: closing < 0 ? p.danger : p.ink,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _changeText(day),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              fontFeatures: tabular,
              color: change > 0 && !_obscured ? p.income : p.inkMuted,
            ),
          ),
          const SizedBox(height: 22),
          const Divider(),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Figure(
                    label: 'Opened',
                    amount: day.opening,
                    masked: _obscured,
                  ),
                ),
                VerticalDivider(width: 24, color: p.rule),
                Expanded(
                  child: _Figure(
                    label: 'In',
                    amount: day.income,
                    masked: _obscured,
                    color: day.income > 0 ? p.income : null,
                  ),
                ),
                VerticalDivider(width: 24, color: p.rule),
                Expanded(
                  child: _Figure(
                    label: 'Out',
                    amount: day.expense,
                    masked: _obscured,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  final String label;
  final double amount;
  final bool masked;
  final Color? color;

  const _Figure({
    required this.label,
    required this.amount,
    required this.masked,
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
          child: Money(
            amount.abs(),
            sign: amount < 0 ? '−' : '',
            masked: masked,
            color: color ?? context.palette.ink,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}
