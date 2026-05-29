import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../controllers/sync_controller.dart';
import '../../models/transaction.dart';
import '../../utils/theme.dart';

class SmsSyncScreen extends StatefulWidget {
  const SmsSyncScreen({super.key});

  @override
  State<SmsSyncScreen> createState() => _SmsSyncScreenState();
}

class _SmsSyncScreenState extends State<SmsSyncScreen> {
  final _syncCtrl = Get.find<SyncController>();
  DateTimeRange? _dateRange;
  List<Transaction> _preview = [];
  final Set<int> _selected = {};
  bool _loading = false;
  bool _imported = false;

  @override
  void initState() {
    super.initState();
    _dateRange = DateTimeRange(
      start: DateTime.now().subtract(const Duration(days: 90)),
      end: DateTime.now(),
    );
  }

  Future<void> _scan() async {
    setState(() {
      _loading = true;
      _imported = false;
      _preview = [];
      _selected.clear();
    });

    final txns = await _syncCtrl.scanAndPreview(since: _dateRange?.start);

    if (_syncCtrl.syncStatus.value == SyncStatus.permissionDenied) {
      setState(() => _loading = false);
      _showPermissionDialog();
      return;
    }

    setState(() {
      _preview = txns;
      _selected.addAll(List.generate(txns.length, (i) => i));
      _loading = false;
    });
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SpenseColors.surface,
        title: const Text('SMS Permission Required'),
        content: Text(
          _syncCtrl.errorMessage.value.contains('permanently')
              ? 'SMS permission was permanently denied. Please enable it in your phone Settings > Apps > Spense > Permissions.'
              : 'Spense needs access to your SMS inbox to detect payment transactions. No messages are sent or shared.',
          style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(color: SpenseColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          if (_syncCtrl.errorMessage.value.contains('permanently'))
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                openAppSettings();
              },
              child: const Text('Open Settings'),
            )
          else
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _scan();
              },
              child: const Text('Grant Permission'),
            ),
        ],
      ),
    );
  }

  Future<void> _import() async {
    if (_selected.isEmpty) return;

    final selectedTxns = _selected.map((i) => _preview[i]).toList();
    await _syncCtrl.importTransactions(selectedTxns);

    setState(() => _imported = true);

    Get.snackbar(
      'SMS Sync Complete',
      '${_syncCtrl.newTransactionsImported.value} new transactions imported',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: SpenseColors.surface,
      colorText: SpenseColors.textPrimary,
      margin: const EdgeInsets.all(16),
    );
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      initialDateRange: _dateRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: SpenseColors.primary,
              onPrimary: Colors.white,
              surface: SpenseColors.surface,
              onSurface: SpenseColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _dateRange = picked;
        _preview = [];
        _selected.clear();
        _imported = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('MMM d');
    final currFmt = NumberFormat.currency(locale: 'en_IN', symbol: '\u20B9', decimalDigits: 0);
    final timeFmt = DateFormat.jm();

    return Scaffold(
      backgroundColor: SpenseColors.background,
      appBar: AppBar(title: const Text('SMS Sync')),
      body: Column(
        children: [
          _buildHeader(dateFmt),
          if (_preview.isNotEmpty) _buildSelectionBar(currFmt),
          if (_preview.isNotEmpty)
            Expanded(child: _buildTransactionList(dateFmt, currFmt, timeFmt))
          else if (!_loading && _preview.isEmpty)
            _buildEmptyState(),
        ],
      ),
      bottomNavigationBar: _preview.isNotEmpty && !_imported
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton(
                  onPressed: _selected.isNotEmpty ? _import : null,
                  child: Text('Import ${_selected.length} transaction${_selected.length == 1 ? '' : 's'}'),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildHeader(DateFormat dateFmt) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: SpenseColors.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.sms_rounded, size: 20, color: SpenseColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Scan SMS for transactions',
                            style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          'Reads bank SMS from your inbox to detect payments',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: SpenseColors.textMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_syncCtrl.lastSyncTime.value != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline_rounded,
                          size: 14, color: SpenseColors.positive),
                      const SizedBox(width: 6),
                      Text(
                        'Last synced: ${DateFormat.yMMMd().add_jm().format(_syncCtrl.lastSyncTime.value!)}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: SpenseColors.textMuted),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDateRange,
                      icon: const Icon(Icons.date_range_rounded, size: 18),
                      label: Text(
                        _dateRange != null
                            ? '${dateFmt.format(_dateRange!.start)} \u2014 ${dateFmt.format(_dateRange!.end)}'
                            : 'Pick date range',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: _loading ? null : _scan,
                    icon: _loading
                        ? const SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.sync_rounded, size: 18),
                    label: Text(_loading ? 'Scanning...' : 'Scan'),
                  ),
                ],
              ),
              if (_loading)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Obx(() => Row(
                    children: [
                      const SizedBox(
                        width: 14, height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Scanned ${_syncCtrl.totalMessagesScanned.value} messages...',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: SpenseColors.textMuted),
                      ),
                    ],
                  )),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectionBar(NumberFormat currFmt) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          Text(
            '${_preview.length} transaction${_preview.length == 1 ? '' : 's'} found',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: SpenseColors.textSecondary),
          ),
          const Spacer(),
          TextButton(
            onPressed: () {
              setState(() {
                if (_selected.length == _preview.length) {
                  _selected.clear();
                } else {
                  _selected.addAll(List.generate(_preview.length, (i) => i));
                }
              });
            },
            child: Text(_selected.length == _preview.length ? 'Deselect all' : 'Select all'),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionList(DateFormat dateFmt, NumberFormat currFmt, DateFormat timeFmt) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _preview.length,
      itemBuilder: (context, index) {
        final txn = _preview[index];
        final selected = _selected.contains(index);
        final isOutgoing = txn.type.isOutgoing;

        return Card(
          color: selected ? SpenseColors.primary.withOpacity(0.05) : null,
          margin: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            onTap: () {
              setState(() {
                if (selected) {
                  _selected.remove(index);
                } else {
                  _selected.add(index);
                }
              });
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: selected,
                    activeColor: SpenseColors.primary,
                    onChanged: (_) {
                      setState(() {
                        if (selected) {
                          _selected.remove(index);
                        } else {
                          _selected.add(index);
                        }
                      });
                    },
                    visualDensity: VisualDensity.compact,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 28, height: 28,
                              decoration: BoxDecoration(
                                color: txn.category.color.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(txn.category.icon, size: 14, color: txn.category.color),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                txn.displayName,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                            Text(
                              '${isOutgoing ? "-" : "+"}${currFmt.format(txn.amount)}',
                              style: SpenseTheme.monoAmount(
                                fontSize: 14,
                                color: isOutgoing ? SpenseColors.negative : SpenseColors.positive,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (txn.rawSms != null)
                          Text(
                            txn.rawSms!,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: SpenseColors.textMuted, fontSize: 11),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(txn.mode.icon, size: 11, color: SpenseColors.textMuted),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '${txn.mode.label} \u00B7 ${txn.channel ?? "Unknown"} \u00B7 ${dateFmt.format(txn.date)}, ${timeFmt.format(txn.date)}',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: SpenseColors.textMuted, fontSize: 10),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (txn.category != TransactionCategory.other)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: txn.category.color.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  txn.category.label,
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: txn.category.color,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Expanded(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sms_rounded, size: 48,
                color: SpenseColors.textMuted.withOpacity(0.5)),
            const SizedBox(height: 12),
            const Text('Select a date range and tap Scan',
                style: TextStyle(color: SpenseColors.textSecondary)),
            const SizedBox(height: 6),
            Text(
              'We read your bank SMS to detect payments.\nNo messages are sent or shared.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: SpenseColors.textMuted, fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
