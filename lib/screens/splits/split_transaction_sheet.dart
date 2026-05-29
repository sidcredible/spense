import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/group_controller.dart';
import '../../controllers/transaction_controller.dart';
import '../../models/transaction.dart';
import '../../utils/theme.dart';
import '../../utils/micro_interactions.dart';

class SplitTransactionSheet extends StatefulWidget {
  final Transaction transaction;
  const SplitTransactionSheet({super.key, required this.transaction});

  @override
  State<SplitTransactionSheet> createState() => _SplitTransactionSheetState();
}

class _SplitTransactionSheetState extends State<SplitTransactionSheet> {
  String? _selectedGroupId;

  @override
  Widget build(BuildContext context) {
    final gc = Get.find<GroupController>();
    final currFmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
      decoration: const BoxDecoration(
        color: SpenseColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: SpenseColors.border, borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text('Split expense', style: Theme.of(context).textTheme.headlineSmall),
                const Spacer(),
                IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: widget.transaction.category.color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(widget.transaction.category.icon, color: widget.transaction.category.color, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.transaction.displayName, style: Theme.of(context).textTheme.titleSmall),
                          Text(widget.transaction.category.label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: SpenseColors.textMuted)),
                        ],
                      ),
                    ),
                    Text(currFmt.format(widget.transaction.amount), style: SpenseTheme.monoAmount(fontSize: 16)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Choose a group', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: SpenseColors.textSecondary)),
            ),
          ),
          const SizedBox(height: 8),

          Flexible(
            child: Obx(() => ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: gc.groups.length,
              itemBuilder: (context, index) {
                final group = gc.groups[index];
                final selected = _selectedGroupId == group.id;
                final splitAmount = widget.transaction.amount / group.members.length;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    color: selected ? SpenseColors.primary.withOpacity(0.08) : null,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: selected ? SpenseColors.primary : SpenseColors.border,
                        width: selected ? 1.5 : 0.5,
                      ),
                    ),
                    child: InkWell(
                      onTap: () => setState(() => _selectedGroupId = group.id),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 40, height: 40,
                              decoration: BoxDecoration(
                                color: SpenseColors.primary.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Text(
                                  group.name[0].toUpperCase(),
                                  style: const TextStyle(color: SpenseColors.primary, fontWeight: FontWeight.w700, fontSize: 18),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(group.name, style: Theme.of(context).textTheme.titleSmall),
                                  Text(
                                    '${group.members.length} members · ${currFmt.format(splitAmount)} each',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: SpenseColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            if (selected) const Icon(Icons.check_circle_rounded, color: SpenseColors.primary),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            )),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _selectedGroupId != null ? _splitIt : null,
                child: const Text('Split equally'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _splitIt() {
    if (_selectedGroupId == null) return;

    final gc = Get.find<GroupController>();
    final tc = Get.find<TransactionController>();

    gc.splitTransactionToGroup(
      groupId: _selectedGroupId!,
      description: widget.transaction.displayName,
      amount: widget.transaction.amount,
      category: widget.transaction.category.name,
    );

    final index = tc.transactions.indexWhere((t) => t.id == widget.transaction.id);
    if (index >= 0) {
      tc.transactions[index] = widget.transaction.copyWith(isSplit: true, splitGroupId: _selectedGroupId);
    }

    Navigator.of(context).pop();
    Get.snackbar(
      'Split added',
      '${widget.transaction.displayName} split with group',
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
