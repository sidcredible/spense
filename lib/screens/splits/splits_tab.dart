import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/group_controller.dart';
import '../../utils/theme.dart';
import 'group_detail_screen.dart';
import 'create_group_screen.dart';

class SplitsTab extends StatelessWidget {
  const SplitsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = Get.find<GroupController>();
    final currFmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return SafeArea(
      child: Scaffold(
        backgroundColor: SpenseColors.background,
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              snap: true,
              title: const Text('Splits'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.add_rounded),
                  onPressed: () => _showCreateGroup(context),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: Obx(() {
                if (gc.groups.isEmpty) return _EmptyState(onCreateGroup: () => _showCreateGroup(context));

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Text(
                        '${gc.groups.length} group${gc.groups.length == 1 ? '' : 's'}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: SpenseColors.textMuted),
                      ),
                    ),
                    ...gc.groups.map((group) {
                      final myBalance = gc.getMyBalance(group.id);
                      final isPositive = myBalance >= 0;
                      final totalSpent = gc.getTotalGroupSpending(group.id);

                      return _GroupCard(
                        group: group,
                        balance: myBalance,
                        isPositive: isPositive,
                        totalSpent: totalSpent,
                        currFmt: currFmt,
                        onTap: () => Get.to(() => GroupDetailScreen(groupId: group.id)),
                      );
                    }),
                    const SizedBox(height: 100),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateGroup(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CreateGroupSheet(),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final SpenseGroup group;
  final double balance;
  final bool isPositive;
  final double totalSpent;
  final NumberFormat currFmt;
  final VoidCallback onTap;

  const _GroupCard({
    required this.group,
    required this.balance,
    required this.isPositive,
    required this.totalSpent,
    required this.currFmt,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: SpenseColors.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          group.name.substring(0, 1).toUpperCase(),
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: SpenseColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(group.name, style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 2),
                          Text(
                            group.members.map((m) => m.name.split(' ').first).join(', '),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: SpenseColors.textMuted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          balance.abs() < 1 ? 'Settled' : '${isPositive ? "you get" : "you owe"}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: balance.abs() < 1
                                ? SpenseColors.textMuted
                                : isPositive ? SpenseColors.positive : SpenseColors.negative,
                          ),
                        ),
                        if (balance.abs() >= 1)
                          Text(
                            currFmt.format(balance.abs()),
                            style: SpenseTheme.monoAmount(
                              fontSize: 16,
                              color: isPositive ? SpenseColors.positive : SpenseColors.negative,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: SpenseColors.background,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.receipt_long_rounded, size: 14, color: SpenseColors.textMuted),
                      const SizedBox(width: 6),
                      Text(
                        'Total: ${currFmt.format(totalSpent)}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: SpenseColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onCreateGroup;
  const _EmptyState({required this.onCreateGroup});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 60),
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(color: SpenseColors.primary.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.people_rounded, size: 36, color: SpenseColors.primary),
          ),
          const SizedBox(height: 20),
          Text('Split expenses with friends', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            'Create a group to start splitting expenses\nor tap "Split" on any transaction.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: SpenseColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onCreateGroup,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create a group'),
          ),
        ],
      ),
    );
  }
}
