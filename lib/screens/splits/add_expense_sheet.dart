import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/group_controller.dart';
import '../../utils/theme.dart';
import '../../utils/micro_interactions.dart';

enum SplitMethod { equal, custom, shares, percentage }

class AddExpenseSheet extends StatefulWidget {
  final SpenseGroup group;
  const AddExpenseSheet({super.key, required this.group});

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  final _descController = TextEditingController();
  final _amountController = TextEditingController();
  String _paidByMemberId = 'user_self';
  SplitMethod _method = SplitMethod.equal;

  final Map<String, TextEditingController> _customCtrls = {};
  final Map<String, TextEditingController> _shareCtrls = {};
  final Map<String, TextEditingController> _pctCtrls = {};

  @override
  void initState() {
    super.initState();
    for (final m in widget.group.members) {
      _customCtrls[m.id] = TextEditingController();
      _shareCtrls[m.id] = TextEditingController(text: '1');
      final equalPct = (100.0 / widget.group.members.length).toStringAsFixed(1);
      _pctCtrls[m.id] = TextEditingController(text: equalPct);
    }
  }

  @override
  void dispose() {
    _descController.dispose();
    _amountController.dispose();
    for (final c in [..._customCtrls.values, ..._shareCtrls.values, ..._pctCtrls.values]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _amount => double.tryParse(_amountController.text.trim()) ?? 0;

  Map<String, double> _calculateSplits() {
    final amount = _amount;
    if (amount <= 0) return {};

    switch (_method) {
      case SplitMethod.equal:
        final share = amount / widget.group.members.length;
        return {for (final m in widget.group.members) m.id: double.parse(share.toStringAsFixed(2))};

      case SplitMethod.custom:
        return {
          for (final m in widget.group.members)
            m.id: double.tryParse(_customCtrls[m.id]?.text ?? '') ?? 0,
        };

      case SplitMethod.shares:
        final totalShares = widget.group.members.fold<double>(
          0, (sum, m) => sum + (double.tryParse(_shareCtrls[m.id]?.text ?? '') ?? 0),
        );
        if (totalShares <= 0) return {};
        return {
          for (final m in widget.group.members)
            m.id: double.parse(
              (amount * (double.tryParse(_shareCtrls[m.id]?.text ?? '') ?? 0) / totalShares).toStringAsFixed(2),
            ),
        };

      case SplitMethod.percentage:
        return {
          for (final m in widget.group.members)
            m.id: double.parse(
              (amount * (double.tryParse(_pctCtrls[m.id]?.text ?? '') ?? 0) / 100).toStringAsFixed(2),
            ),
        };
    }
  }

  String? _validateSplits() {
    final amount = _amount;
    if (amount <= 0) return null;

    final splits = _calculateSplits();
    final total = splits.values.fold(0.0, (a, b) => a + b);

    switch (_method) {
      case SplitMethod.equal:
        return null;
      case SplitMethod.custom:
        final diff = (total - amount).abs();
        if (diff > 0.5) return 'Splits add up to ₹${total.toStringAsFixed(0)}, should be ₹${amount.toStringAsFixed(0)}';
        return null;
      case SplitMethod.shares:
        final totalShares = widget.group.members.fold<double>(
          0, (sum, m) => sum + (double.tryParse(_shareCtrls[m.id]?.text ?? '') ?? 0),
        );
        if (totalShares <= 0) return 'Enter at least one share';
        return null;
      case SplitMethod.percentage:
        final totalPct = widget.group.members.fold<double>(
          0, (sum, m) => sum + (double.tryParse(_pctCtrls[m.id]?.text ?? '') ?? 0),
        );
        if ((totalPct - 100).abs() > 0.5) return 'Percentages add up to ${totalPct.toStringAsFixed(1)}%, should be 100%';
        return null;
    }
  }

  void _submit() {
    final desc = _descController.text.trim();
    final amount = _amount;
    if (desc.isEmpty || amount <= 0) return;
    if (_validateSplits() != null) return;

    HapticFeedback.mediumImpact();
    final gc = Get.find<GroupController>();
    gc.addExpenseToGroup(
      groupId: widget.group.id,
      description: desc,
      amount: amount,
      paidByMemberId: _paidByMemberId,
      splits: _calculateSplits(),
    );

    Navigator.of(context).pop();
    Get.snackbar('Expense added', '$desc — ₹${amount.toStringAsFixed(0)}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: SpenseColors.surface,
        colorText: SpenseColors.textPrimary,
        margin: const EdgeInsets.all(16));
  }

  void _prefillCustomFromEqual() {
    final amount = _amount;
    if (amount <= 0) return;
    final share = amount / widget.group.members.length;
    for (final m in widget.group.members) {
      _customCtrls[m.id]?.text = share.toStringAsFixed(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final currFmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final validation = _validateSplits();

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: SpenseColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: SpenseColors.border, borderRadius: BorderRadius.circular(2)))),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Text('Add expense', style: Theme.of(context).textTheme.headlineSmall),
                  const Spacer(),
                  IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _descController,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'What was it for?'),
                textCapitalization: TextCapitalization.sentences,
              ),
            ),
            const SizedBox(height: 12),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(hintText: 'Amount (₹)', prefixText: '₹ '),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(height: 16),

            // Paid by
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Paid by', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: SpenseColors.textSecondary)),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: widget.group.members.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final member = widget.group.members[index];
                  final selected = _paidByMemberId == member.id;
                  return PressableScale(
                    onTap: () => setState(() => _paidByMemberId = member.id),
                    pressScale: 0.93,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? SpenseColors.primary.withOpacity(0.15) : SpenseColors.background,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? SpenseColors.primary : SpenseColors.border,
                          width: selected ? 1.5 : 0.5,
                        ),
                      ),
                      child: Text(
                        member.name.split(' ').first,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: selected ? SpenseColors.primaryLight : SpenseColors.textSecondary,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            // Split method tabs
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Split method', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: SpenseColors.textSecondary)),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: SplitMethod.values.map((m) {
                  final selected = _method == m;
                  final label = switch (m) {
                    SplitMethod.equal => '= Equal',
                    SplitMethod.custom => '₹ Custom',
                    SplitMethod.shares => '÷ Shares',
                    SplitMethod.percentage => '% Percent',
                  };
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: PressableScale(
                      onTap: () {
                        setState(() => _method = m);
                        if (m == SplitMethod.custom) _prefillCustomFromEqual();
                      },
                      pressScale: 0.93,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: selected ? SpenseColors.primary : SpenseColors.background,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: selected ? SpenseColors.primary : SpenseColors.border,
                          ),
                        ),
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: selected ? Colors.white : SpenseColors.textSecondary,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),

            _buildSplitDetails(currFmt),

            if (validation != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, size: 14, color: SpenseColors.warning),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(validation, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: SpenseColors.warning)),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: PressableScale(
                  onTap: _descController.text.isNotEmpty && _amount > 0 && validation == null ? _submit : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: _descController.text.isNotEmpty && _amount > 0 && validation == null
                          ? SpenseColors.primary
                          : SpenseColors.primary.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        'Add expense',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSplitDetails(NumberFormat currFmt) {
    final amount = _amount;

    switch (_method) {
      case SplitMethod.equal:
        if (amount <= 0) return const SizedBox.shrink();
        final share = amount / widget.group.members.length;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: widget.group.members.asMap().entries.map((e) {
                  return StaggeredSlideIn(
                    index: e.key,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: e.value.color.withOpacity(0.15),
                            child: Text(e.value.initials, style: TextStyle(fontSize: 8, color: e.value.color, fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(width: 8),
                          Text(e.value.name.split(' ').first, style: Theme.of(context).textTheme.bodySmall),
                          const Spacer(),
                          Text(currFmt.format(share), style: SpenseTheme.monoAmount(fontSize: 13, color: SpenseColors.textSecondary)),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        );

      case SplitMethod.custom:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: widget.group.members.map((m) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: m.color.withOpacity(0.15),
                      child: Text(m.initials, style: TextStyle(fontSize: 8, color: m.color, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(width: 70, child: Text(m.name.split(' ').first, style: Theme.of(context).textTheme.bodySmall)),
                    Expanded(
                      child: TextField(
                        controller: _customCtrls[m.id],
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(hintText: '0', prefixText: '₹ ', isDense: true),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );

      case SplitMethod.shares:
        final totalShares = widget.group.members.fold<double>(
          0, (sum, m) => sum + (double.tryParse(_shareCtrls[m.id]?.text ?? '') ?? 0),
        );
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: widget.group.members.map((m) {
              final shareVal = double.tryParse(_shareCtrls[m.id]?.text ?? '') ?? 0;
              final shareAmount = totalShares > 0 && amount > 0
                  ? amount * shareVal / totalShares
                  : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: m.color.withOpacity(0.15),
                      child: Text(m.initials, style: TextStyle(fontSize: 8, color: m.color, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(width: 60, child: Text(m.name.split(' ').first, style: Theme.of(context).textTheme.bodySmall)),
                    SizedBox(
                      width: 60,
                      child: TextField(
                        controller: _shareCtrls[m.id],
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(isDense: true, suffixText: 'x'),
                        textAlign: TextAlign.center,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 14, color: SpenseColors.textMuted),
                    const SizedBox(width: 8),
                    Text(
                      shareAmount > 0 ? currFmt.format(shareAmount) : '—',
                      style: SpenseTheme.monoAmount(fontSize: 12, color: SpenseColors.textSecondary),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );

      case SplitMethod.percentage:
        final totalPct = widget.group.members.fold<double>(
          0, (sum, m) => sum + (double.tryParse(_pctCtrls[m.id]?.text ?? '') ?? 0),
        );
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              ...widget.group.members.map((m) {
                final pct = double.tryParse(_pctCtrls[m.id]?.text ?? '') ?? 0;
                final pctAmount = amount > 0 ? amount * pct / 100 : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: m.color.withOpacity(0.15),
                        child: Text(m.initials, style: TextStyle(fontSize: 8, color: m.color, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(width: 60, child: Text(m.name.split(' ').first, style: Theme.of(context).textTheme.bodySmall)),
                      SizedBox(
                        width: 70,
                        child: TextField(
                          controller: _pctCtrls[m.id],
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(isDense: true, suffixText: '%'),
                          textAlign: TextAlign.center,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 14, color: SpenseColors.textMuted),
                      const SizedBox(width: 8),
                      Text(
                        pctAmount > 0 ? currFmt.format(pctAmount) : '—',
                        style: SpenseTheme.monoAmount(fontSize: 12, color: SpenseColors.textSecondary),
                      ),
                    ],
                  ),
                );
              }),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'Total: ${totalPct.toStringAsFixed(1)}%',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: (totalPct - 100).abs() < 0.5 ? SpenseColors.positive : SpenseColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    }
  }
}
