import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/group_controller.dart';
import '../../controllers/transaction_controller.dart';
import '../../models/transaction.dart';
import '../../utils/theme.dart';
import '../splits/split_transaction_sheet.dart';

class TransactionDetailScreen extends StatefulWidget {
  final Transaction transaction;
  const TransactionDetailScreen({super.key, required this.transaction});

  @override
  State<TransactionDetailScreen> createState() => _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  late Transaction transaction = widget.transaction;

  @override
  Widget build(BuildContext context) {
    final isOutgoing = transaction.type.isOutgoing;
    final amountColor = isOutgoing ? SpenseColors.negative : SpenseColors.positive;
    final amountPrefix = isOutgoing ? '- ' : '+ ';
    final currFmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
    final dateFmt = DateFormat('EEEE, d MMMM yyyy');
    final timeFmt = DateFormat('h:mm a');

    return Scaffold(
      backgroundColor: SpenseColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            snap: true,
            title: const Text('Transaction'),
            actions: [
              if (!transaction.isSplit && transaction.type == PaymentType.debit)
                TextButton.icon(
                  onPressed: () => _showSplit(context),
                  icon: const Icon(Icons.call_split_rounded, size: 18),
                  label: const Text('Split'),
                  style: TextButton.styleFrom(foregroundColor: SpenseColors.primary),
                ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded),
                color: SpenseColors.surface,
                onSelected: (v) {
                  if (v == 'category') _changeCategory(context);
                  if (v == 'irrelevant') _toggleIrrelevant();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'category',
                    child: Row(children: [
                      Icon(Icons.label_outline_rounded, size: 18),
                      SizedBox(width: 12),
                      Text('Change category'),
                    ]),
                  ),
                  PopupMenuItem(
                    value: 'irrelevant',
                    child: Row(children: [
                      Icon(
                        transaction.isIrrelevant
                            ? Icons.visibility_rounded
                            : Icons.visibility_off_rounded,
                        size: 18,
                      ),
                      const SizedBox(width: 12),
                      Text(transaction.isIrrelevant
                          ? 'Mark as relevant'
                          : 'Mark as irrelevant'),
                    ]),
                  ),
                ],
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  const SizedBox(height: 8),

                  // Hero amount section
                  _AmountHero(
                    amount: currFmt.format(transaction.amount),
                    prefix: amountPrefix,
                    color: amountColor,
                    category: transaction.category,
                    displayName: transaction.displayName,
                  ),

                  if (transaction.isIrrelevant) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: SpenseColors.textMuted.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.visibility_off_rounded,
                              size: 16, color: SpenseColors.textMuted),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Excluded from your spending totals & reports',
                              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: SpenseColors.textMuted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Info rows
                  Card(
                    child: Column(
                      children: [
                        _InfoRow(
                          icon: Icons.calendar_today_rounded,
                          label: 'Date',
                          value: dateFmt.format(transaction.date),
                        ),
                        const Divider(height: 0),
                        _InfoRow(
                          icon: Icons.access_time_rounded,
                          label: 'Time',
                          value: timeFmt.format(transaction.date),
                        ),
                        const Divider(height: 0),
                        _InfoRow(
                          icon: transaction.type.isOutgoing
                              ? Icons.arrow_upward_rounded
                              : Icons.arrow_downward_rounded,
                          label: 'Type',
                          value: transaction.type.label,
                          valueColor: amountColor,
                        ),
                        const Divider(height: 0),
                        _InfoRow(
                          icon: transaction.mode.icon,
                          label: 'Payment Mode',
                          value: transaction.mode.label,
                        ),
                        if (transaction.channel != null) ...[
                          const Divider(height: 0),
                          _InfoRow(
                            icon: Icons.account_balance_rounded,
                            label: 'Channel',
                            value: transaction.channel!,
                          ),
                        ],
                        const Divider(height: 0),
                        _InfoRow(
                          icon: transaction.category.icon,
                          label: 'Category',
                          value: transaction.category.label,
                          valueColor: transaction.category.color,
                        ),
                        if (transaction.accountNumber != null) ...[
                          const Divider(height: 0),
                          _InfoRow(
                            icon: Icons.credit_card_rounded,
                            label: 'Account',
                            value: transaction.accountNumber!,
                          ),
                        ],
                      ],
                    ),
                  ),

                  if (transaction.description != null) ...[
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.notes_rounded, size: 18, color: SpenseColors.textMuted),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Note', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: SpenseColors.textMuted)),
                                  const SizedBox(height: 4),
                                  Text(transaction.description!, style: Theme.of(context).textTheme.bodyMedium),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Split status
                  if (transaction.isSplit) ...[
                    const SizedBox(height: 16),
                    _SplitStatusCard(transaction: transaction),
                  ],

                  // Raw SMS
                  if (transaction.rawSms != null) ...[
                    const SizedBox(height: 16),
                    _RawSmsCard(sms: transaction.rawSms!),
                  ],

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: (!transaction.isSplit && transaction.type == PaymentType.debit)
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _changeCategory(context),
                        icon: const Icon(Icons.edit_rounded, size: 18),
                        label: const Text('Edit category'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _showSplit(context),
                        icon: const Icon(Icons.call_split_rounded, size: 18),
                        label: const Text('Split'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  void _showSplit(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SplitTransactionSheet(transaction: transaction),
    );
  }

  Future<void> _toggleIrrelevant() async {
    final next = !transaction.isIrrelevant;
    await Get.find<TransactionController>().setIrrelevant(transaction, next);
    setState(() => transaction = transaction.copyWith(isIrrelevant: next));
    Get.snackbar(
      next ? 'Marked irrelevant' : 'Marked relevant',
      next
          ? 'This payment won\'t count towards your spending.'
          : 'This payment is back in your spending totals.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: SpenseColors.surface,
      colorText: SpenseColors.textPrimary,
      margin: const EdgeInsets.all(16),
    );
  }

  Future<void> _changeCategory(BuildContext context) async {
    final picked = await showModalBottomSheet<TransactionCategory>(
      context: context,
      backgroundColor: SpenseColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CategoryPicker(selected: transaction.category),
    );
    if (picked != null && picked != transaction.category) {
      await Get.find<TransactionController>().setCategory(transaction, picked);
      setState(() => transaction = transaction.copyWith(category: picked));
    }
  }
}

class _CategoryPicker extends StatelessWidget {
  final TransactionCategory selected;
  const _CategoryPicker({required this.selected});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: SpenseColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Text('Choose category',
                    style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ),
          Flexible(
            child: GridView.count(
              shrinkWrap: true,
              crossAxisCount: 3,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              childAspectRatio: 0.95,
              children: kCategoryDisplayOrder.map((cat) {
                final isSelected = cat == selected;
                return GestureDetector(
                  onTap: () => Navigator.pop(context, cat),
                  child: Container(
                    margin: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? cat.color.withValues(alpha: 0.15)
                          : SpenseColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? cat.color : SpenseColors.border,
                        width: isSelected ? 1.5 : 0.5,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(cat.icon, size: 26, color: cat.color),
                        const SizedBox(height: 8),
                        Text(
                          cat.label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: isSelected
                                    ? SpenseColors.textPrimary
                                    : SpenseColors.textSecondary,
                              ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountHero extends StatelessWidget {
  final String amount;
  final String prefix;
  final Color color;
  final TransactionCategory category;
  final String displayName;

  const _AmountHero({
    required this.amount,
    required this.prefix,
    required this.color,
    required this.category,
    required this.displayName,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: category.color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(category.icon, size: 36, color: category.color),
        ),
        const SizedBox(height: 16),
        Text(
          displayName,
          style: Theme.of(context).textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(prefix, style: SpenseTheme.monoAmount(fontSize: 32, color: color)),
            Text(amount, style: SpenseTheme.monoAmount(fontSize: 32, color: color)),
          ],
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 18, color: SpenseColors.textMuted),
          const SizedBox(width: 12),
          Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: SpenseColors.textMuted)),
          const Spacer(),
          if (valueColor != null)
            Container(
              width: 8, height: 8,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(color: valueColor, shape: BoxShape.circle),
            ),
          Text(value, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _SplitStatusCard extends StatelessWidget {
  final Transaction transaction;
  const _SplitStatusCard({required this.transaction});

  @override
  Widget build(BuildContext context) {
    final gc = Get.find<GroupController>();
    final group = gc.groups.firstWhereOrNull((g) => g.id == transaction.splitGroupId);

    return Card(
      color: SpenseColors.primary.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: SpenseColors.primary.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: SpenseColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.call_split_rounded, size: 20, color: SpenseColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Split with group', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: SpenseColors.primary)),
                  if (group != null)
                    Text(
                      '${group.name} · ${group.members.length} members',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: SpenseColors.textSecondary),
                    ),
                ],
              ),
            ),
            const Icon(Icons.check_circle_rounded, color: SpenseColors.primary, size: 22),
          ],
        ),
      ),
    );
  }
}

class _RawSmsCard extends StatefulWidget {
  final String sms;
  const _RawSmsCard({required this.sms});

  @override
  State<_RawSmsCard> createState() => _RawSmsCardState();
}

class _RawSmsCardState extends State<_RawSmsCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: () => setState(() => _expanded = !_expanded),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.sms_rounded, size: 18, color: SpenseColors.textMuted),
                  const SizedBox(width: 10),
                  Text('Original SMS', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: SpenseColors.textSecondary)),
                  const Spacer(),
                  Icon(
                    _expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                    size: 20, color: SpenseColors.textMuted,
                  ),
                ],
              ),
              if (_expanded) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: SpenseColors.background,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    widget.sms,
                    style: SpenseTheme.monoAmount(fontSize: 12, color: SpenseColors.textSecondary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
