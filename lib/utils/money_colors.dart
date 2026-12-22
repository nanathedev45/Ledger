// lib/utils/money_colors.dart
//
// Money in is green. Money out is plain ink: spending is normal, so it isn't
// flagged red. Red is kept for real problems, like an overspent budget.

import 'package:flutter/material.dart';

import '../theme/ledger_theme.dart';

Color incomeColor(BuildContext context) => context.palette.income;

Color expenseColor(BuildContext context) => context.palette.ink;
