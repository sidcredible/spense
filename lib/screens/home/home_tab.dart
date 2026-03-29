import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/transaction_controller.dart';
import '../../utils/theme.dart';
import '../../widgets/avatar/spense_avatar.dart';
import '../../widgets/spending_summary.dart';
import '../../widgets/transaction_card.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final authCtrl = Get.find<AuthController>();
    final txnCtrl = Get.find<TransactionController>();

    return SafeArea(
      child: Obx(() {
        final userName = authCtrl.currentUser.value?.name ?? 'there';
        final firstName = userName.split(' ').first;
        final mood = _calculateMood(txnCtrl);

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _AvatarHeader(name: firstName, mood: mood)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SpendingSummary(
                  currentWeekSpending: txnCtrl.weeklySpending.value,
                  lastWeekSpending: txnCtrl.lastWeekSpending.value,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recent',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    TextButton(
                      onPressed: () {
                        // Switch to Money tab via parent
                      },
                      child: Text(
                        'See all',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: SpenseColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final recent = txnCtrl.recentTransactions;
                  if (index >= recent.length) return null;
                  final t = recent[index];
                  return Column(
                    children: [
                      TransactionCard(transaction: t),
                      if (index < recent.length - 1)
                        const Divider(indent: 68, endIndent: 16),
                    ],
                  );
                },
                childCount: txnCtrl.recentTransactions.length,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        );
      }),
    );
  }

  AvatarMood _calculateMood(TransactionController ctrl) {
    final current = ctrl.weeklySpending.value;
    final last = ctrl.lastWeekSpending.value;
    if (last == 0) return AvatarMood.steady;
    final ratio = current / last;
    if (ratio > 1.5) return AvatarMood.stressed;
    if (ratio > 1.2) return AvatarMood.cautious;
    if (ratio < 0.8) return AvatarMood.thriving;
    return AvatarMood.steady;
  }
}

class _AvatarHeader extends StatelessWidget {
  final String name;
  final AvatarMood mood;

  const _AvatarHeader({required this.name, required this.mood});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          SpenseAvatar(mood: mood, size: 64),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _timeGreeting(),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: SpenseColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  mood.greeting(name),
                  style: Theme.of(context).textTheme.headlineSmall,
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}
