import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import '../utils/spending_period.dart';
import '../utils/theme.dart';

final _inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

/// Horizontal chip row to pick a [SpendingPeriod].
class PeriodSelector extends StatelessWidget {
  final SpendingPeriod selected;
  final ValueChanged<SpendingPeriod> onSelected;
  final List<SpendingPeriod> options;

  const PeriodSelector({
    super.key,
    required this.selected,
    required this.onSelected,
    this.options = const [
      SpendingPeriod.week,
      SpendingPeriod.month,
      SpendingPeriod.threeMonths,
      SpendingPeriod.year,
      SpendingPeriod.all,
    ],
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: options.map((p) {
          final isSelected = p == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onSelected(p),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: isSelected
                      ? SpenseColors.primary.withValues(alpha: 0.15)
                      : SpenseColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? SpenseColors.primary.withValues(alpha: 0.4)
                        : SpenseColors.border,
                    width: 0.5,
                  ),
                ),
                child: Text(
                  p.shortLabel,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: isSelected
                            ? SpenseColors.primary
                            : SpenseColors.textSecondary,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Donut chart of category spend with a total in the center.
class CategoryDonutChart extends StatelessWidget {
  final Map<TransactionCategory, double> data;
  final double size;

  const CategoryDonutChart({super.key, required this.data, this.size = 150});

  @override
  Widget build(BuildContext context) {
    final total = data.values.fold(0.0, (s, v) => s + v);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) => CustomPaint(
              size: Size(size, size),
              painter: _DonutPainter(data: data, progress: t),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Spent',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: SpenseColors.textMuted)),
              const SizedBox(height: 2),
              Text(
                _inr.format(total),
                style: SpenseTheme.monoAmount(
                    fontSize: 18, color: SpenseColors.textPrimary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final Map<TransactionCategory, double> data;
  final double progress;

  _DonutPainter({required this.data, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final total = data.values.fold(0.0, (s, v) => s + v);
    final stroke = size.width * 0.14;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = SpenseColors.border.withValues(alpha: 0.4);
    canvas.drawArc(rect, 0, 2 * math.pi, false, track);

    if (total <= 0) return;

    var start = -math.pi / 2;
    const gap = 0.03;
    for (final entry in data.entries) {
      final sweep = (entry.value / total) * 2 * math.pi * progress;
      if (sweep <= 0) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = entry.key.color;
      final drawSweep = math.max(0.0, sweep - gap);
      canvas.drawArc(rect, start + gap / 2, drawSweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress || old.data != data;
}

/// Ranked list of categories with share bars and amounts.
class CategoryBreakdownList extends StatelessWidget {
  final Map<TransactionCategory, double> data;
  final int maxItems;

  const CategoryBreakdownList({super.key, required this.data, this.maxItems = 6});

  @override
  Widget build(BuildContext context) {
    final total = data.values.fold(0.0, (s, v) => s + v);
    if (total <= 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text('No spending in this period',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: SpenseColors.textMuted)),
        ),
      );
    }

    final entries = data.entries.toList();
    final shown = entries.take(maxItems).toList();
    final restTotal = entries.skip(maxItems).fold(0.0, (s, e) => s + e.value);

    return Column(
      children: [
        ...shown.map((e) => _row(context, e.key.label, e.key.icon, e.key.color,
            e.value, total)),
        if (restTotal > 0)
          _row(context, 'Other categories', Icons.more_horiz_rounded,
              SpenseColors.textMuted, restTotal, total),
      ],
    );
  }

  Widget _row(BuildContext context, String label, IconData icon, Color color,
      double value, double total) {
    final pct = value / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(label,
                          style: Theme.of(context).textTheme.bodyMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                    Text(_inr.format(value),
                        style: SpenseTheme.monoAmount(
                            fontSize: 13, color: SpenseColors.textPrimary)),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: pct),
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.easeOutCubic,
                          builder: (context, v, _) => LinearProgressIndicator(
                            value: v,
                            minHeight: 5,
                            backgroundColor: SpenseColors.border,
                            valueColor: AlwaysStoppedAnimation(color),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${(pct * 100).toStringAsFixed(0)}%',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: SpenseColors.textMuted)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TrendBar {
  final String label;
  final double value;
  const TrendBar(this.label, this.value);
}

/// Simple animated bar chart for spend over time.
class SpendTrendChart extends StatelessWidget {
  final List<TrendBar> bars;
  final double height;

  const SpendTrendChart({super.key, required this.bars, this.height = 120});

  @override
  Widget build(BuildContext context) {
    final maxVal = bars.fold(0.0, (m, b) => math.max(m, b.value));
    if (maxVal <= 0) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text('No spending to chart yet',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: SpenseColors.textMuted)),
        ),
      );
    }

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: bars.map((b) {
          final frac = b.value / maxVal;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: frac),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => FractionallySizedBox(
                          heightFactor: v.clamp(0.02, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: SpenseColors.primary.withValues(
                                  alpha: b.value == maxVal ? 0.9 : 0.45),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    b.label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: SpenseColors.textMuted, fontSize: 9),
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
