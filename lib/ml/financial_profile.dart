// lib/ml/financial_profile.dart
//
// Financial profile engine. Extracts features from a transaction history
// and classifies the user into one of several archetypes based on weighted
// scoring. Produces per-feature reasoning + tailored advice.
//
// Deterministic, explainable, works with any amount of data (including
// zero, which falls back to "Insufficient Data").

import '../models/transaction.dart';

/// The archetypes the engine can classify into.
enum FinancialArchetype {
  insufficientData,
  steadySaver,
  disciplinedBuilder,
  cautiousSpender,
  balancedUser,
  impulseSpender,
  paycheckToPaycheck,
  yoloSpender,
}

/// One feature's contribution to the final score.
class FeatureSignal {
  final String name;
  final double value;
  final String interpretation;

  const FeatureSignal({
    required this.name,
    required this.value,
    required this.interpretation,
  });
}

/// One piece of advice.
class Advice {
  final String headline;
  final String detail;
  final String severity; // 'positive' | 'neutral' | 'warning'

  const Advice({
    required this.headline,
    required this.detail,
    required this.severity,
  });
}

/// The computed profile.
class FinancialProfile {
  final FinancialArchetype archetype;
  final String archetypeLabel;
  final String summary;
  final List<FeatureSignal> signals;
  final List<Advice> advice;
  final double confidence;

  const FinancialProfile({
    required this.archetype,
    required this.archetypeLabel,
    required this.summary,
    required this.signals,
    required this.advice,
    required this.confidence,
  });
}

/// Internal helper — replaces the Dart 3 record tuple used earlier.
class _ArchetypeMeta {
  final String label;
  final String summary;
  const _ArchetypeMeta(this.label, this.summary);
}

/// Compute a profile from transactions over the last `windowDays` days.
FinancialProfile computeProfile(
    List<MoneyTransaction> transactions, {
      int windowDays = 30,
      double? monthlyBudget,
    }) {
  final now = DateTime.now();
  final start = now.subtract(Duration(days: windowDays));

  final inWindow = transactions
      .where((t) => t.dateTime.isAfter(start))
      .toList(growable: false);

  if (inWindow.isEmpty) {
    return const FinancialProfile(
      archetype: FinancialArchetype.insufficientData,
      archetypeLabel: 'Not enough yet',
      summary: 'Record a few weeks of money in and out and a pattern will show here.',
      signals: [],
      advice: [
        Advice(
          headline: 'Record both directions',
          detail:
          'This reads the last 30 days. It needs some money in as well as '
              'money out to say anything useful.',
          severity: 'neutral',
        ),
      ],
      confidence: 0.0,
    );
  }

  // ── Feature extraction ─────────────────────────────────────────────
  double totalIncome = 0;
  double totalExpense = 0;
  final expenseByDay = <int, double>{};

  for (final t in inWindow) {
    if (t.isIncome) {
      totalIncome += t.amount;
    } else {
      totalExpense += t.amount;
      final day = t.dateTime.day;
      expenseByDay[day] = (expenseByDay[day] ?? 0) + t.amount;
    }
  }

  final savingsRate =
  totalIncome > 0 ? (totalIncome - totalExpense) / totalIncome : 0.0;
  final expenseRatio = totalIncome > 0 ? totalExpense / totalIncome : 1.0;

  // Coefficient of variation of daily expenses.
  double variance = 0;
  if (expenseByDay.isNotEmpty) {
    final mean = totalExpense / expenseByDay.length;
    variance = expenseByDay.values
        .map((v) => (v - mean) * (v - mean))
        .fold(0.0, (a, b) => a + b) /
        expenseByDay.length;
  }
  final stdev = variance > 0 ? _sqrt(variance) : 0.0;
  final cv = totalExpense > 0 ? stdev / (totalExpense / 30.0) : 0.0;

  final perWeek = inWindow.length / (windowDays / 7.0);

  // ── Signals ────────────────────────────────────────────────────────
  final signals = <FeatureSignal>[
    FeatureSignal(
      name: 'Savings rate',
      value: savingsRate.clamp(0.0, 1.0),
      interpretation: savingsRate >= 0.3
          ? 'You keep ${(savingsRate * 100).toStringAsFixed(0)}% of what comes in.'
          : savingsRate >= 0.1
          ? 'You keep ${(savingsRate * 100).toStringAsFixed(0)}% of what comes in.'
          : savingsRate >= 0
          ? 'You keep ${(savingsRate * 100).toStringAsFixed(0)}% of what comes in.'
          : 'More went out than came in.',
    ),
    FeatureSignal(
      name: 'Spent of income',
      value: expenseRatio.clamp(0.0, 2.0) / 2.0,
      interpretation: expenseRatio <= 0.7
          ? 'Plenty of room left over.'
          : expenseRatio <= 1.0
          ? 'Most of what comes in goes out.'
          : 'Spending is above income.',
    ),
    FeatureSignal(
      name: 'Steadiness',
      value: (1.0 - cv.clamp(0.0, 1.0)).clamp(0.0, 1.0),
      interpretation: cv < 0.5
          ? 'Days look much the same.'
          : 'A few days carry most of the spending.',
    ),
    FeatureSignal(
      name: 'Entries per week',
      value: (perWeek / 20.0).clamp(0.0, 1.0),
      interpretation: perWeek > 10
          ? '${perWeek.toStringAsFixed(1)} a week. Detailed record.'
          : perWeek > 3
          ? '${perWeek.toStringAsFixed(1)} a week.'
          : '${perWeek.toStringAsFixed(1)} a week. Some entries may be missing.',
    ),
  ];

  // ── Archetype scoring ──────────────────────────────────────────────
  final scores = <FinancialArchetype, double>{
    FinancialArchetype.steadySaver: 0,
    FinancialArchetype.disciplinedBuilder: 0,
    FinancialArchetype.cautiousSpender: 0,
    FinancialArchetype.balancedUser: 0,
    FinancialArchetype.impulseSpender: 0,
    FinancialArchetype.paycheckToPaycheck: 0,
    FinancialArchetype.yoloSpender: 0,
  };

  if (savingsRate >= 0.4) {
    scores[FinancialArchetype.steadySaver] =
        scores[FinancialArchetype.steadySaver]! + 3;
    scores[FinancialArchetype.disciplinedBuilder] =
        scores[FinancialArchetype.disciplinedBuilder]! + 2;
  } else if (savingsRate >= 0.2) {
    scores[FinancialArchetype.steadySaver] =
        scores[FinancialArchetype.steadySaver]! + 2;
    scores[FinancialArchetype.balancedUser] =
        scores[FinancialArchetype.balancedUser]! + 1;
  } else if (savingsRate >= 0.05) {
    scores[FinancialArchetype.balancedUser] =
        scores[FinancialArchetype.balancedUser]! + 2;
    scores[FinancialArchetype.cautiousSpender] =
        scores[FinancialArchetype.cautiousSpender]! + 1;
  } else if (savingsRate >= 0) {
    scores[FinancialArchetype.paycheckToPaycheck] =
        scores[FinancialArchetype.paycheckToPaycheck]! + 2;
    scores[FinancialArchetype.cautiousSpender] =
        scores[FinancialArchetype.cautiousSpender]! + 1;
  } else {
    scores[FinancialArchetype.yoloSpender] =
        scores[FinancialArchetype.yoloSpender]! + 3;
    scores[FinancialArchetype.paycheckToPaycheck] =
        scores[FinancialArchetype.paycheckToPaycheck]! + 2;
  }

  if (cv < 0.5 && totalExpense > 0) {
    scores[FinancialArchetype.disciplinedBuilder] =
        scores[FinancialArchetype.disciplinedBuilder]! + 1.5;
    scores[FinancialArchetype.steadySaver] =
        scores[FinancialArchetype.steadySaver]! + 1;
  } else if (cv > 1.0) {
    scores[FinancialArchetype.impulseSpender] =
        scores[FinancialArchetype.impulseSpender]! + 2;
    scores[FinancialArchetype.yoloSpender] =
        scores[FinancialArchetype.yoloSpender]! + 1;
  }

  if (expenseRatio > 1.0) {
    scores[FinancialArchetype.yoloSpender] =
        scores[FinancialArchetype.yoloSpender]! + 1.5;
  } else if (expenseRatio < 0.6 && totalIncome > 0) {
    scores[FinancialArchetype.disciplinedBuilder] =
        scores[FinancialArchetype.disciplinedBuilder]! + 1;
  }

  var best = FinancialArchetype.balancedUser;
  var bestScore = -1.0;
  scores.forEach((arch, score) {
    if (score > bestScore) {
      bestScore = score;
      best = arch;
    }
  });

  final sortedScores = scores.values.toList()..sort((a, b) => b.compareTo(a));
  final margin =
  sortedScores.length > 1 ? (sortedScores[0] - sortedScores[1]) : 1.0;
  final confidence = (margin / 3.0).clamp(0.0, 1.0);

  final meta = _archetypeMeta(best);
  final advice = _generateAdvice(
    archetype: best,
    savingsRate: savingsRate,
    expenseRatio: expenseRatio,
    cv: cv,
    monthlyBudget: monthlyBudget,
  );

  return FinancialProfile(
    archetype: best,
    archetypeLabel: meta.label,
    summary: meta.summary,
    signals: signals,
    advice: advice,
    confidence: confidence,
  );
}

_ArchetypeMeta _archetypeMeta(FinancialArchetype arch) {
  switch (arch) {
    case FinancialArchetype.steadySaver:
      return const _ArchetypeMeta(
        'Steady saver',
        'A good share of what comes in stays put, month after month.',
      );
    case FinancialArchetype.disciplinedBuilder:
      return const _ArchetypeMeta(
        'Careful builder',
        'Spending is predictable and some money is left over.',
      );
    case FinancialArchetype.cautiousSpender:
      return const _ArchetypeMeta(
        'Careful spender',
        'Spending is under control, but little is being kept back.',
      );
    case FinancialArchetype.balancedUser:
      return const _ArchetypeMeta(
        'Even keel',
        'Money in and money out roughly match.',
      );
    case FinancialArchetype.impulseSpender:
      return const _ArchetypeMeta(
        'Spiky spender',
        'Most days are quiet, then a few days take a big bite.',
      );
    case FinancialArchetype.paycheckToPaycheck:
      return const _ArchetypeMeta(
        'Spent as it lands',
        'Money goes out almost as fast as it comes in.',
      );
    case FinancialArchetype.yoloSpender:
      return const _ArchetypeMeta(
        'Running short',
        'More is going out than coming in.',
      );
    case FinancialArchetype.insufficientData:
      return const _ArchetypeMeta(
        'Not enough yet',
        'Record a few more entries to see a pattern.',
      );
  }
}

List<Advice> _generateAdvice({
  required FinancialArchetype archetype,
  required double savingsRate,
  required double expenseRatio,
  required double cv,
  double? monthlyBudget,
}) {
  final tips = <Advice>[];

  switch (archetype) {
    case FinancialArchetype.steadySaver:
      tips.add(const Advice(
        headline: 'Raise the target',
        detail: 'You are keeping plenty back. A higher savings target '
            'would put that margin somewhere on purpose.',
        severity: 'positive',
      ));
      break;
    case FinancialArchetype.disciplinedBuilder:
      tips.add(const Advice(
        headline: 'Name the leftover',
        detail: 'What is left at the end of the month tends to get spent. '
            'Move part of it to Savings when it comes in.',
        severity: 'positive',
      ));
      break;
    case FinancialArchetype.cautiousSpender:
      tips.add(const Advice(
        headline: 'Keep back 5% more',
        detail: 'Next month, move 5% of each payment to Savings the day '
            'it arrives.',
        severity: 'neutral',
      ));
      break;
    case FinancialArchetype.balancedUser:
      tips.add(const Advice(
        headline: 'Pay yourself first',
        detail: 'In and out match, so nothing is left over. Set a small '
            'savings amount aside before spending starts.',
        severity: 'neutral',
      ));
      break;
    case FinancialArchetype.impulseSpender:
      tips.add(const Advice(
        headline: 'Look at the big days',
        detail: 'A handful of days drive the total. Check them in Reports '
            'and see what they have in common.',
        severity: 'warning',
      ));
      break;
    case FinancialArchetype.paycheckToPaycheck:
      tips.add(const Advice(
        headline: 'Keep a small buffer',
        detail: 'Hold back even GH₵50 a month. Dropping one regular '
            'expense is usually the easiest way to find it.',
        severity: 'warning',
      ));
      break;
    case FinancialArchetype.yoloSpender:
      tips.add(const Advice(
        headline: 'Cut the top three',
        detail: 'Find your three biggest categories in Reports and set '
            'a budget for each, a fifth below this month.',
        severity: 'warning',
      ));
      break;
    case FinancialArchetype.insufficientData:
      break;
  }

  if (expenseRatio > 0.9 && expenseRatio <= 1.0) {
    tips.add(const Advice(
      headline: 'Under 10% left over',
      detail: 'Over 90% of income is going out. A small cut on either '
          'side tips the month into savings.',
      severity: 'warning',
    ));
  }
  if (cv > 1.2) {
    tips.add(const Advice(
      headline: 'Uneven days',
      detail: 'Spending swings a lot from day to day. The weekly report '
          'shows which days.',
      severity: 'neutral',
    ));
  }
  if (savingsRate < 0.1 && savingsRate >= 0) {
    tips.add(Advice(
      headline: 'Set a savings target',
      detail: monthlyBudget != null
          ? 'Start at a tenth. Your budgets add up to '
          'GH₵ ${monthlyBudget.toStringAsFixed(0)}, so try '
          'GH₵ ${(monthlyBudget * 0.1).toStringAsFixed(0)} a month.'
          : 'Start at a tenth of what comes in this month.',
      severity: 'neutral',
    ));
  }

  return tips;
}

double _sqrt(double x) {
  if (x <= 0) return 0;
  var guess = x;
  for (var i = 0; i < 20; i++) {
    guess = 0.5 * (guess + x / guess);
  }
  return guess;
}