import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../utils/theme.dart';
import '../utils/micro_interactions.dart';

class SpendingSummary extends StatelessWidget {
  final double currentWeekSpending;
  final double lastWeekSpending;
  final String label;

  const SpendingSummary({
    super.key,
    required this.currentWeekSpending,
    required this.lastWeekSpending,
    this.label = 'This Week',
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final diff = lastWeekSpending > 0
        ? ((currentWeekSpending - lastWeekSpending) / lastWeekSpending * 100)
        : 0.0;
    final isUp = diff > 0;
    final progress = lastWeekSpending > 0
        ? (currentWeekSpending / lastWeekSpending).clamp(0.0, 1.5)
        : 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: SpenseColors.textSecondary)),
                if (lastWeekSpending > 0)
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.elasticOut,
                    builder: (context, value, child) {
                      return Transform.scale(scale: value, child: child);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: (isUp ? SpenseColors.negative : SpenseColors.positive).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isUp ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                            size: 14,
                            color: isUp ? SpenseColors.negative : SpenseColors.positive,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${diff.abs().toStringAsFixed(0)}%',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: isUp ? SpenseColors.negative : SpenseColors.positive,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            AnimatedCount(
              value: currentWeekSpending,
              formatter: (v) => fmt.format(v),
              style: SpenseTheme.monoAmount(fontSize: 26, color: SpenseColors.textPrimary),
            ),
            const SizedBox(height: 12),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: progress.clamp(0.0, 1.0)),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 6,
                    backgroundColor: SpenseColors.border,
                    valueColor: AlwaysStoppedAnimation(
                      progress > 1.0 ? SpenseColors.negative : SpenseColors.primary,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 6),
            Text(
              lastWeekSpending > 0 ? 'vs ${fmt.format(lastWeekSpending)} last week' : 'Start of your spending journey',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: SpenseColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
