import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import '../utils/theme.dart';
import '../utils/micro_interactions.dart';

class TransactionCard extends StatelessWidget {
  final Transaction transaction;
  final VoidCallback? onTap;
  final VoidCallback? onSplitTap;

  const TransactionCard({
    super.key,
    required this.transaction,
    this.onTap,
    this.onSplitTap,
  });

  @override
  Widget build(BuildContext context) {
    final isOutgoing = transaction.type.isOutgoing;
    final amountColor = isOutgoing ? SpenseColors.negative : SpenseColors.positive;
    final amountPrefix = isOutgoing ? '-' : '+';
    final amountStr = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    ).format(transaction.amount);

    return PressableScale(
      onTap: onTap,
      pressScale: 0.98,
      haptic: false,
      child: Opacity(
        opacity: transaction.isIrrelevant ? 0.45 : 1.0,
        child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            _CategoryBadge(category: transaction.category),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.displayName,
                    style: Theme.of(context).textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(transaction.mode.icon, size: 12, color: SpenseColors.textMuted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _buildSubtitle(),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: SpenseColors.textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$amountPrefix$amountStr',
                  style: SpenseTheme.monoAmount(fontSize: 15, color: amountColor),
                ),
                if (!transaction.isSplit && transaction.type == PaymentType.debit)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: PressableScale(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        onSplitTap?.call();
                      },
                      pressScale: 0.9,
                      haptic: false,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          border: Border.all(color: SpenseColors.primary.withOpacity(0.4)),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Split',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: SpenseColors.primary, fontSize: 10),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }

  String _buildSubtitle() {
    final parts = <String>[];
    if (transaction.channel != null) parts.add(transaction.channel!);
    parts.add(transaction.category.label);
    parts.add(DateFormat.jm().format(transaction.date));
    return parts.join(' · ');
  }
}

class _CategoryBadge extends StatelessWidget {
  final TransactionCategory category;
  const _CategoryBadge({required this.category});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.elasticOut,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: child,
        );
      },
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: category.color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(category.icon, size: 20, color: category.color),
      ),
    );
  }
}
