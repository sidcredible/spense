import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/transaction_controller.dart';
import '../../models/transaction.dart';
import '../../utils/spending_period.dart';
import '../../utils/theme.dart';
import '../../widgets/spending_charts.dart';
import '../../widgets/transaction_card.dart';
import '../splits/split_transaction_sheet.dart';
import '../sms/sms_sync_screen.dart';
import '../transaction/transaction_detail_screen.dart';

class MoneyTab extends StatefulWidget {
  const MoneyTab({super.key});

  @override
  State<MoneyTab> createState() => _MoneyTabState();
}

class _MoneyTabState extends State<MoneyTab> {
  TransactionCategory? _selectedCategory;
  SpendingPeriod _period = SpendingPeriod.month;

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<TransactionController>();

    return SafeArea(
      child: Obx(() {
        final range = _period.range();
        final filtered = ctrl.filtered(range: range, category: _selectedCategory)
          ..sort((a, b) => b.date.compareTo(a.date));
        final totalFmt = NumberFormat.currency(
          locale: 'en_IN',
          symbol: '₹',
          decimalDigits: 0,
        );
        final spent = filtered
            .where((t) => t.type == PaymentType.debit && !t.isIrrelevant)
            .fold(0.0, (s, t) => s + t.amount);

        return CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              snap: true,
              title: const Text('Money'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.sms_rounded),
                  tooltip: 'SMS Sync',
                  onPressed: () => Get.to(() => const SmsSyncScreen()),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: PeriodSelector(
                selected: _period,
                onSelected: (p) => setState(() => _period = p),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 8)),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _FilterChip(
                      label: 'All',
                      isSelected: _selectedCategory == null,
                      onTap: () => setState(() => _selectedCategory = null),
                    ),
                    ...kCategoryDisplayOrder.map((cat) => _FilterChip(
                          label: cat.label,
                          isSelected: _selectedCategory == cat,
                          onTap: () => setState(() => _selectedCategory = cat),
                        )),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${filtered.length} transaction${filtered.length == 1 ? '' : 's'}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: SpenseColors.textMuted),
                    ),
                    Text(
                      'Spent ${totalFmt.format(spent)}',
                      style: SpenseTheme.monoAmount(
                          fontSize: 13, color: SpenseColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 4)),
            ..._buildGroupedList(context, filtered),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        );
      }),
    );
  }

  List<Widget> _buildGroupedList(
    BuildContext context,
    List<Transaction> transactions,
  ) {
    final groups = <String, List<Transaction>>{};
    final dateFmt = DateFormat('EEEE, MMM d');
    final today = DateTime.now();

    for (final t in transactions) {
      String key;
      final diff = today.difference(t.date).inDays;
      if (diff == 0) {
        key = 'Today';
      } else if (diff == 1) {
        key = 'Yesterday';
      } else {
        key = dateFmt.format(t.date);
      }
      groups.putIfAbsent(key, () => []).add(t);
    }

    final widgets = <Widget>[];
    for (final entry in groups.entries) {
      widgets.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              entry.key,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: SpenseColors.textMuted,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
      );
      widgets.add(
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final t = entry.value[index];
              return Column(
                children: [
                  TransactionCard(
                    transaction: t,
                    onTap: () => Get.to(() => TransactionDetailScreen(transaction: t)),
                    onSplitTap: () => showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => SplitTransactionSheet(transaction: t),
                    ),
                  ),
                  if (index < entry.value.length - 1)
                    const Divider(indent: 68, endIndent: 16),
                ],
              );
            },
            childCount: entry.value.length,
          ),
        ),
      );
    }

    if (widgets.isEmpty) {
      widgets.add(
        SliverFillRemaining(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.receipt_long_rounded,
                  size: 48,
                  color: SpenseColors.textMuted,
                ),
                const SizedBox(height: 12),
                Text(
                  'No transactions found',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: SpenseColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return widgets;
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? SpenseColors.primary.withOpacity(0.15)
                : SpenseColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? SpenseColors.primary.withOpacity(0.4)
                  : SpenseColors.border,
              width: 0.5,
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: isSelected ? SpenseColors.primary : SpenseColors.textSecondary,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}
