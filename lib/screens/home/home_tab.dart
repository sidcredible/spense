import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/sync_controller.dart';
import '../../controllers/transaction_controller.dart';
import '../../models/transaction.dart';
import '../../utils/spending_period.dart';
import '../../utils/theme.dart';
import '../../widgets/avatar/spense_avatar.dart';
import '../../widgets/spending_charts.dart';
import '../sms/sms_sync_screen.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  SpendingPeriod _period = SpendingPeriod.month;

  @override
  Widget build(BuildContext context) {
    final authCtrl = Get.find<AuthController>();
    final txnCtrl = Get.find<TransactionController>();

    return SafeArea(
      child: Obx(() {
        final userName = authCtrl.currentUser.value?.name ?? 'there';
        final firstName = userName.split(' ').first;
        final mood = _calculateMood(txnCtrl);
        final newCount = txnCtrl.newSyncCount.value;
        final hasTransactions = txnCtrl.transactions.isNotEmpty;

        final range = _period.range();
        final breakdown = txnCtrl.categoryBreakdown(range);
        final spent = txnCtrl.spendingInRange(range);
        final income = txnCtrl.incomeInRange(range);

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _AvatarHeader(name: firstName, mood: mood)),
            if (newCount > 0)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: GestureDetector(
                    onTap: () => txnCtrl.clearNewSyncCount(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: SpenseColors.positive.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: SpenseColors.positive.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.sync_rounded, size: 16, color: SpenseColors.positive),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '$newCount new transaction${newCount == 1 ? '' : 's'} synced from SMS',
                              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: SpenseColors.positive,
                              ),
                            ),
                          ),
                          const Icon(Icons.close_rounded, size: 14, color: SpenseColors.positive),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (hasTransactions) ...[
              SliverToBoxAdapter(
                child: PeriodSelector(
                  selected: _period,
                  onSelected: (p) => setState(() => _period = p),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _OverviewCard(
                    breakdown: breakdown,
                    spent: spent,
                    income: income,
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _TrendCard(bars: _buildTrend(txnCtrl)),
                ),
              ),
            ] else
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyState(),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        );
      }),
    );
  }

  /// Effective window for the trend chart. For "All time" we derive the start
  /// from the earliest transaction.
  DateTimeRange _effectiveRange(TransactionController ctrl) {
    final r = _period.range();
    if (r != null) return r;
    final dates = ctrl.transactions
        .where((t) => !t.isIrrelevant)
        .map((t) => t.date);
    final start = dates.isEmpty
        ? DateTime.now().subtract(const Duration(days: 30))
        : dates.reduce((a, b) => a.isBefore(b) ? a : b);
    return DateTimeRange(
      start: DateTime(start.year, start.month, start.day),
      end: DateTime.now(),
    );
  }

  List<TrendBar> _buildTrend(TransactionController ctrl) {
    final range = _effectiveRange(ctrl);
    final byDay = {for (final e in ctrl.dailySpend(range)) e.key: e.value};
    final startDay = DateTime(range.start.year, range.start.month, range.start.day);
    final endDay = DateTime(range.end.year, range.end.month, range.end.day);
    final days = endDay.difference(startDay).inDays + 1;

    double sumDays(DateTime from, DateTime to) {
      var total = 0.0;
      for (var d = from; !d.isAfter(to); d = d.add(const Duration(days: 1))) {
        total += byDay[DateTime(d.year, d.month, d.day)] ?? 0;
      }
      return total;
    }

    if (days <= 8) {
      return List.generate(days, (i) {
        final d = startDay.add(Duration(days: i));
        return TrendBar(DateFormat('E').format(d).substring(0, 1),
            byDay[d] ?? 0);
      });
    } else if (days <= 70) {
      // weekly buckets
      final bars = <TrendBar>[];
      var cursor = startDay;
      while (!cursor.isAfter(endDay)) {
        final wkEnd = cursor.add(const Duration(days: 6));
        final to = wkEnd.isAfter(endDay) ? endDay : wkEnd;
        bars.add(TrendBar(DateFormat('d/M').format(cursor), sumDays(cursor, to)));
        cursor = wkEnd.add(const Duration(days: 1));
      }
      return bars;
    } else {
      // monthly buckets
      final bars = <TrendBar>[];
      var y = startDay.year, m = startDay.month;
      while (y < endDay.year || (y == endDay.year && m <= endDay.month)) {
        final from = DateTime(y, m, 1);
        final to = DateTime(y, m + 1, 0); // last day of month
        bars.add(TrendBar(DateFormat('MMM').format(from),
            sumDays(from.isBefore(startDay) ? startDay : from,
                to.isAfter(endDay) ? endDay : to)));
        m++;
        if (m > 12) {
          m = 1;
          y++;
        }
      }
      return bars;
    }
  }

  AvatarMood _calculateMood(TransactionController ctrl) {
    if (ctrl.transactions.isEmpty) return AvatarMood.steady;

    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));
    final recent = ctrl.transactions
        .where((t) => !t.isIrrelevant && t.date.isAfter(weekAgo));

    double credits = 0, debits = 0;
    for (final t in recent) {
      if (t.type == PaymentType.credit || t.type == PaymentType.refund) {
        credits += t.amount;
      } else {
        debits += t.amount;
      }
    }

    if (credits > debits) return AvatarMood.thriving;
    if (debits == 0 && credits == 0) return AvatarMood.steady;

    final ratio = debits / (credits > 0 ? credits : debits);
    if (ratio > 5) return AvatarMood.stressed;
    if (ratio > 2) return AvatarMood.cautious;
    return AvatarMood.steady;
  }
}

class _OverviewCard extends StatelessWidget {
  final Map<TransactionCategory, double> breakdown;
  final double spent;
  final double income;

  const _OverviewCard({
    required this.breakdown,
    required this.spent,
    required this.income,
  });

  @override
  Widget build(BuildContext context) {
    final inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CategoryDonutChart(data: breakdown, size: 130),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _stat(context, 'Spent', inr.format(spent), SpenseColors.negative),
                      const SizedBox(height: 12),
                      _stat(context, 'Received', inr.format(income), SpenseColors.positive),
                      const SizedBox(height: 12),
                      _stat(
                        context,
                        'Net',
                        '${income - spent >= 0 ? '+' : '-'}${inr.format((income - spent).abs())}',
                        income - spent >= 0
                            ? SpenseColors.positive
                            : SpenseColors.negative,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (breakdown.isNotEmpty) ...[
              const Divider(height: 28),
              CategoryBreakdownList(data: breakdown),
            ],
          ],
        ),
      ),
    );
  }

  Widget _stat(BuildContext context, String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: SpenseColors.textMuted)),
        const SizedBox(height: 2),
        Text(value, style: SpenseTheme.monoAmount(fontSize: 18, color: color)),
      ],
    );
  }
}

class _TrendCard extends StatelessWidget {
  final List<TrendBar> bars;
  const _TrendCard({required this.bars});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Spending trend',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            SpendTrendChart(bars: bars),
          ],
        ),
      ),
    );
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

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final syncCtrl = Get.find<SyncController>();

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: SpenseColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.sms_rounded, size: 36, color: SpenseColors.primary),
          ),
          const SizedBox(height: 20),
          Text(
            'No transactions yet',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Sync your SMS to automatically detect payments from your bank messages.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: SpenseColors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Get.to(() => const SmsSyncScreen()),
            icon: const Icon(Icons.sync_rounded, size: 20),
            label: const Text('Sync SMS'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
            ),
          ),
          const SizedBox(height: 12),
          Obx(() {
            if (syncCtrl.syncStatus.value == SyncStatus.syncing) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Syncing...',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: SpenseColors.textMuted,
                    ),
                  ),
                ],
              );
            }
            return const SizedBox.shrink();
          }),
        ],
      ),
    );
  }
}
