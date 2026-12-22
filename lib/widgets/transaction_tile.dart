// lib/widgets/transaction_tile.dart
//
// One ledger line:
//   13:20   Lunch with friends            −GH₵ 45.00
//           Food
// The title is the note the user typed, falling back to the category name.

import 'package:flutter/material.dart';

import '../models/category.dart';
import '../models/transaction.dart';
import '../theme/ledger_theme.dart';
import '../utils/currency_format.dart';
import '../utils/date_format.dart';
import '../utils/money_colors.dart';
import 'ledger_ui.dart';

class TransactionTile extends StatelessWidget {
  final MoneyTransaction transaction;

  /// Show only the time (the list is already grouped by day).
  final bool timeOnly;

  const TransactionTile({
    Key? key,
    required this.transaction,
    this.timeOnly = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final isIncome = transaction.isIncome;

    final category = Categories.byId(transaction.categoryId);
    final categoryLabel =
        category?.label ?? (isIncome ? 'Money in' : 'Money out');
    final note = transaction.source;
    final title = (note != null && note.isNotEmpty) ? note : categoryLabel;
    final when = timeOnly
        ? formatTime(transaction.dateTime)
        : formatDateTime(transaction.dateTime);

    return Semantics(
      label: '${isIncome ? 'Received' : 'Spent'} '
          'GH₵ ${formatAmount(transaction.amount)}, $title, $when',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: timeOnly ? 52 : 0,
              child: timeOnly
                  ? Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(
                        when,
                        style: TextStyle(
                          fontSize: 13,
                          color: p.inkMuted,
                          fontFeatures: tabular,
                        ),
                      ),
                    )
                  : null,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                      height: 1.2,
                    ),
                  ),
                  if (title != categoryLabel || !timeOnly) ...[
                    const SizedBox(height: 3),
                    Text(
                      timeOnly ? categoryLabel : '$categoryLabel · $when',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: p.inkMuted),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 16),
            Flexible(
              child: Align(
                alignment: Alignment.topRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topRight,
                  child: Money(
                    transaction.amount,
                    // U+2212 minus, not a hyphen.
                    sign: isIncome ? '+' : '−',
                    color: isIncome ? incomeColor(context) : p.ink,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
