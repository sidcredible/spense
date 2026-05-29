import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/sync_controller.dart';
import '../../controllers/transaction_controller.dart';
import '../../models/transaction.dart';
import '../../utils/theme.dart';
import '../sms/sms_sync_screen.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final authCtrl = Get.find<AuthController>();
    final txnCtrl = Get.find<TransactionController>();

    return SafeArea(
      child: Obx(() {
        final user = authCtrl.currentUser.value;
        final categoryBreakdown = txnCtrl.categoryBreakdown();

        return CustomScrollView(
          slivers: [
            const SliverAppBar(
              floating: true,
              snap: true,
              title: Text('Me'),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: SpenseColors.primary.withOpacity(0.15),
                          child: Text(
                            (user?.name ?? 'U').substring(0, 1).toUpperCase(),
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              color: SpenseColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.name ?? 'User',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user?.email ?? '',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: SpenseColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_rounded, size: 20),
                          onPressed: () {},
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Text(
                  'Spending by Category',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: _buildCategoryBars(context, categoryBreakdown),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                child: Text(
                  'Settings',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Card(
                  child: Column(
                    children: [
                      _SettingsItem(
                        icon: Icons.notifications_rounded,
                        label: 'Notifications',
                        onTap: () {},
                      ),
                      const Divider(height: 0),
                      Obx(() {
                        final syncCtrl = Get.find<SyncController>();
                        final lastSync = syncCtrl.lastSyncTime.value;
                        final subtitle = lastSync != null
                            ? 'Last synced ${DateFormat.yMMMd().add_jm().format(lastSync)}'
                            : 'Scan messages for payments';
                        return _SettingsItem(
                          icon: Icons.sms_rounded,
                          label: 'Sync SMS transactions',
                          subtitle: subtitle,
                          onTap: () => Get.to(() => const SmsSyncScreen()),
                        );
                      }),
                      const Divider(height: 0),
                      _SettingsItem(
                        icon: Icons.currency_rupee_rounded,
                        label: 'Default Currency',
                        subtitle: user?.defaultCurrency ?? 'INR',
                        onTap: () {},
                      ),
                      const Divider(height: 0),
                      _SettingsItem(
                        icon: Icons.download_rounded,
                        label: 'Export Data',
                        onTap: () {},
                      ),
                      const Divider(height: 0),
                      _SettingsItem(
                        icon: Icons.logout_rounded,
                        label: 'Sign Out',
                        isDestructive: true,
                        onTap: () => authCtrl.signOut(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        );
      }),
    );
  }

  List<Widget> _buildCategoryBars(
    BuildContext context,
    Map<TransactionCategory, double> breakdown,
  ) {
    if (breakdown.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'No spending data yet',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: SpenseColors.textMuted,
            ),
          ),
        ),
      ];
    }

    final sorted = breakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxVal = sorted.first.value;

    return sorted.take(5).map((entry) {
      final ratio = maxVal > 0 ? entry.value / maxVal : 0.0;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(entry.key.icon, size: 18, color: entry.key.color),
            const SizedBox(width: 10),
            SizedBox(
              width: 80,
              child: Text(
                entry.key.label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: SpenseColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 8,
                  backgroundColor: SpenseColors.border,
                  valueColor: AlwaysStoppedAnimation(entry.key.color),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '₹${entry.value.toInt()}',
              style: SpenseTheme.monoAmount(
                fontSize: 12,
                color: SpenseColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }).toList();
  }
}

class _SettingsItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool isDestructive;

  const _SettingsItem({
    required this.icon,
    required this.label,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? SpenseColors.negative : SpenseColors.textPrimary;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color.withOpacity(0.7)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: color,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: SpenseColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null)
              trailing!
            else if (onTap != null)
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: SpenseColors.textMuted,
              ),
          ],
        ),
      ),
    );
  }
}
