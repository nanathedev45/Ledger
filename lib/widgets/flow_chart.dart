// lib/widgets/flow_chart.dart
//
// Money in above the baseline, money out below it, one column per day.
// Both halves share a scale so a tall green bar and a deep ink bar of the
// same length mean the same amount.

import 'package:flutter/material.dart';

import '../reports/reports.dart';
import '../theme/ledger_theme.dart';

class FlowChart extends StatelessWidget {
  final List<DayBucket> days;
  final String Function(int index, DateTime date) label;
  final DateTime? highlight;
  final double height;

  const FlowChart({
    Key? key,
    required this.days,
    required this.label,
    this.highlight,
    this.height = 150,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    var peak = 0.0;
    for (final d in days) {
      if (d.income > peak) peak = d.income;
      if (d.expense > peak) peak = d.expense;
    }
    final scale = peak <= 0 ? 1.0 : peak;
    final half = (height - 22) / 2;

    return Semantics(
      label: 'Chart of money in and out per day',
      child: SizedBox(
        height: height,
        child: LayoutBuilder(builder: (context, constraints) {
          final slot = constraints.maxWidth / (days.isEmpty ? 1 : days.length);
          final barWidth = (slot * 0.56).clamp(2.0, 18.0);
          return Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: half,
                child: Container(height: 1, color: p.rule),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < days.length; i++)
                    Expanded(
                      child: Column(
                        children: [
                          SizedBox(
                            height: half,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: _bar(days[i].income / scale * half,
                                  barWidth, p.income, top: true),
                            ),
                          ),
                          const SizedBox(height: 1),
                          SizedBox(
                            height: half - 1,
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: _bar(days[i].expense / scale * half,
                                  barWidth, p.ink, top: false),
                            ),
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 16,
                            child: Text(
                              label(i, days[i].date),
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              style: TextStyle(
                                fontSize: 11,
                                fontFeatures: tabular,
                                fontWeight: _isHighlight(days[i].date)
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: _isHighlight(days[i].date)
                                    ? p.ink
                                    : p.inkMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          );
        }),
      ),
    );
  }

  bool _isHighlight(DateTime d) {
    final h = highlight;
    return h != null && d.year == h.year && d.month == h.month && d.day == h.day;
  }

  Widget _bar(double length, double width, Color color, {required bool top}) {
    if (length <= 0) return const SizedBox.shrink();
    final r = Radius.circular(width < 6 ? 1 : 2);
    return Container(
      width: width,
      height: length < 2 ? 2 : length,
      decoration: BoxDecoration(
        color: color,
        borderRadius: top
            ? BorderRadius.only(topLeft: r, topRight: r)
            : BorderRadius.only(bottomLeft: r, bottomRight: r),
      ),
    );
  }
}
