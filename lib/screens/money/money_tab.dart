import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/transaction_controller.dart';
import '../../models/transaction.dart';
import '../../utils/theme.dart';
import '../../widgets/transaction_card.dart';

class MoneyTab extends StatefulWidget {
  const MoneyTab({super.key});

  @override
  State<MoneyTab> createState() => _MoneyTabState();
}

class _MoneyTabState extends State<MoneyTab> {
  TransactionCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<TransactionController>();

    return SafeArea(
      child: Obx(() {
        final filtered = ctrl.getByCategory(_selectedCategory);
        final totalFmt = NumberFormat.currency(
          locale: 'en_IN',
          symbol: '₹',
          decimalDigits: 0,
        );

        return CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              snap: true,
              title: const Text('Money'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () {},
                ),
              ],
            ),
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
                    ...TransactionCategory.values
                        .where((c) => c != TransactionCategory.salary)
                        .map((cat) => _FilterChip(
                              label: cat.label,
                              isSelected: _selectedCategory == cat,
                              onTap: () => setState(() => _selectedCategory = cat),
                            )),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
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
                  TransactionCard(transaction: t),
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
                Icon(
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
