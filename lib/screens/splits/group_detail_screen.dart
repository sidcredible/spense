import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/group_controller.dart';
import '../../utils/theme.dart';
import 'add_expense_sheet.dart';

class GroupDetailScreen extends StatelessWidget {
  final String groupId;
  const GroupDetailScreen({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    final gc = Get.find<GroupController>();
    final currFmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final dateFmt = DateFormat('MMM d');
    final timeFmt = DateFormat.jm();

    return Scaffold(
      backgroundColor: SpenseColors.background,
      body: Obx(() {
        final group = gc.groups.firstWhereOrNull((g) => g.id == groupId);
        if (group == null) return const Center(child: Text('Group not found'));

        final expenses = gc.getExpensesForGroup(groupId);
        final settlements = gc.getSettlements(groupId);
        final myBalance = gc.getMyBalance(groupId);

        return CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              snap: true,
              title: Text(group.name),
              actions: [
                IconButton(
                  icon: const Icon(Icons.add_rounded),
                  onPressed: () => _showAddExpense(context, group),
                ),
              ],
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  children: [
                    _BalanceCard(
                      balance: myBalance,
                      currFmt: currFmt,
                      memberCount: group.members.length,
                    ),
                    const SizedBox(height: 12),
                    _MembersRow(group: group, gc: gc),
                  ],
                ),
              ),
            ),

            if (settlements.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Text('Settlements', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: SpenseColors.textMuted)),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Card(
                    child: Column(
                      children: settlements.map((s) {
                        final from = gc.getMember(s['from'] as String);
                        final to = gc.getMember(s['to'] as String);
                        final amount = s['amount'] as double;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          child: Row(
                            children: [
                              _MemberAvatar(name: from.name, color: from.color, size: 28),
                              const SizedBox(width: 8),
                              Expanded(
                                child: RichText(
                                  text: TextSpan(
                                    style: Theme.of(context).textTheme.bodySmall,
                                    children: [
                                      TextSpan(text: from.name.split(' ').first, style: const TextStyle(fontWeight: FontWeight.w600)),
                                      const TextSpan(text: ' pays '),
                                      TextSpan(text: to.name.split(' ').first, style: const TextStyle(fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                              ),
                              Text(currFmt.format(amount), style: SpenseTheme.monoAmount(fontSize: 14, color: SpenseColors.accent)),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ],

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                child: Text('Expenses', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: SpenseColors.textMuted)),
              ),
            ),

            if (expenses.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Text('No expenses yet', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: SpenseColors.textMuted)),
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final expense = expenses[index];
                    final payer = gc.getMember(expense.paidByMemberId);
                    final mySplit = expense.splits['user_self'] ?? 0;

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              _MemberAvatar(name: payer.name, color: payer.color, size: 36),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(expense.description, style: Theme.of(context).textTheme.titleSmall),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${payer.name.split(' ').first} paid · ${dateFmt.format(expense.date)}, ${timeFmt.format(expense.date)}',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: SpenseColors.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    currFmt.format(expense.amount),
                                    style: SpenseTheme.monoAmount(fontSize: 14),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'your share: ${currFmt.format(mySplit)}',
                                    style: Theme.of(context).textTheme.labelSmall?.copyWith(color: SpenseColors.textMuted, fontSize: 10),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: expenses.length,
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddExpense(context, gc.groups.firstWhere((g) => g.id == groupId)),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add expense'),
        backgroundColor: SpenseColors.primary,
        foregroundColor: Colors.white,
      ),
    );
  }

  void _showAddExpense(BuildContext context, SpenseGroup group) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddExpenseSheet(group: group),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final double balance;
  final NumberFormat currFmt;
  final int memberCount;

  const _BalanceCard({required this.balance, required this.currFmt, required this.memberCount});

  @override
  Widget build(BuildContext context) {
    final isPositive = balance >= 0;
    final isSettled = balance.abs() < 1;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isSettled ? 'All settled up!' : isPositive ? 'You are owed' : 'You owe',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: SpenseColors.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isSettled ? '₹0' : currFmt.format(balance.abs()),
                    style: SpenseTheme.monoAmount(
                      fontSize: 28,
                      color: isSettled ? SpenseColors.textMuted : isPositive ? SpenseColors.positive : SpenseColors.negative,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: SpenseColors.surfaceLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.people_rounded, size: 16, color: SpenseColors.textMuted),
                  const SizedBox(width: 6),
                  Text('$memberCount', style: Theme.of(context).textTheme.labelMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MembersRow extends StatelessWidget {
  final SpenseGroup group;
  final GroupController gc;

  const _MembersRow({required this.group, required this.gc});

  @override
  Widget build(BuildContext context) {
    final balances = gc.calculateBalances(group.id);
    final currFmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return SizedBox(
      height: 72,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 0),
        itemCount: group.members.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final member = group.members[index];
          final bal = balances[member.id] ?? 0;
          return Column(
            children: [
              _MemberAvatar(name: member.name, color: member.color, size: 40),
              const SizedBox(height: 4),
              Text(
                member.name.split(' ').first,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: SpenseColors.textSecondary),
              ),
              Text(
                bal.abs() < 1 ? '—' : currFmt.format(bal),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: bal.abs() < 1 ? SpenseColors.textMuted : bal > 0 ? SpenseColors.positive : SpenseColors.negative,
                  fontSize: 9,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MemberAvatar extends StatelessWidget {
  final String name;
  final Color color;
  final double size;

  const _MemberAvatar({required this.name, required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(' ');
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
        : name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: color,
            fontSize: size * 0.36,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
