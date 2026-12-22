// lib/screens/habits_view.dart
//
// Reports › Habits. A plain read-out of the last 30 days: what the pattern
// looks like, the four measures behind it, and what to try next.

import 'package:flutter/material.dart';

import '../ml/financial_profile.dart';
import '../state/budget_state.dart';
import '../state/ledger_state.dart';
import '../theme/ledger_theme.dart';
import '../widgets/ledger_ui.dart';

class HabitsView extends StatelessWidget {
  final LedgerState ledger;
  final BudgetState budget;

  const HabitsView({Key? key, required this.ledger, required this.budget})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([ledger, budget]),
      builder: (context, _) {
        final limits = budget.limits.values;
        final profile = computeProfile(
          ledger.transactions,
          monthlyBudget: limits.isEmpty ? null : limits.reduce((a, b) => a + b),
        );
        return _HabitsBody(profile: profile);
      },
    );
  }
}

class _HabitsBody extends StatelessWidget {
  final FinancialProfile profile;
  const _HabitsBody({required this.profile});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final hasData = profile.archetype != FinancialArchetype.insufficientData;

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('LAST 30 DAYS', style: eyebrow(context)),
              const SizedBox(height: 10),
              Text(
                profile.archetypeLabel,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                profile.summary,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: p.inkMuted,
                  height: 1.45,
                ),
              ),
              if (hasData) ...[
                const SizedBox(height: 12),
                Text(
                  _confidenceText(profile.confidence),
                  style: TextStyle(fontSize: 13, color: p.inkFaint),
                ),
              ],
            ],
          ),
        ),
        if (profile.signals.isNotEmpty) ...[
          const SectionLabel('Measures'),
          const Divider(),
          for (final s in profile.signals) _Measure(signal: s),
        ],
        if (profile.advice.isNotEmpty) ...[
          const SectionLabel('Worth trying'),
          const Divider(),
          for (var i = 0; i < profile.advice.length; i++)
            _Note(index: i + 1, advice: profile.advice[i]),
        ],
      ],
    );
  }

  static String _confidenceText(double c) {
    if (c >= 0.7) return 'A clear pattern.';
    if (c >= 0.4) return 'A likely pattern. More entries will firm it up.';
    return 'A loose fit. Keep recording and check back.';
  }
}

class _Measure extends StatelessWidget {
  final FeatureSignal signal;
  const _Measure({required this.signal});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(signal.name,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w500)),
              ),
              Text(
                (signal.value * 100).toStringAsFixed(0),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  fontFeatures: tabular,
                  color: p.ink,
                ),
              ),
              Text(' / 100',
                  style: TextStyle(fontSize: 12, color: p.inkFaint)),
            ],
          ),
          const SizedBox(height: 8),
          Meter(value: signal.value, height: 3),
          const SizedBox(height: 8),
          Text(signal.interpretation,
              style: TextStyle(fontSize: 13, color: p.inkMuted, height: 1.4)),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  final int index;
  final Advice advice;
  const _Note({required this.index, required this.advice});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final warn = advice.severity == 'warning';
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$index',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                fontFeatures: tabular,
                color: warn ? p.danger : p.inkFaint,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(advice.headline,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(advice.detail,
                    style: TextStyle(
                        fontSize: 14, color: p.inkMuted, height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
