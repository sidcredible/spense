import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/transaction.dart';
import '../services/contact_service.dart';
import '../services/local_storage_service.dart';
import '../services/sms_reader_service.dart';
import '../services/transaction_parser.dart';
import 'transaction_controller.dart';

enum SyncStatus { idle, syncing, done, error, permissionDenied }

class SyncController extends GetxController {
  final Rx<SyncStatus> syncStatus = SyncStatus.idle.obs;
  final RxInt totalMessagesScanned = 0.obs;
  final RxInt transactionsFound = 0.obs;
  final RxInt newTransactionsImported = 0.obs;
  final RxString errorMessage = ''.obs;
  final Rx<DateTime?> lastSyncTime = Rx<DateTime?>(null);
  final RxBool autoSyncEnabled = true.obs;

  final _smsReader = SmsReaderService();
  final _parser = TransactionParser();
  final _storage = LocalStorageService();
  final _contacts = ContactService();

  @override
  void onInit() {
    super.onInit();
    lastSyncTime.value = _storage.getLastSyncTime();
  }

  Future<void> autoSync() async {
    if (!autoSyncEnabled.value) return;

    final hasPermission = await _smsReader.hasPermission();
    if (!hasPermission) return;

    await _contacts.load();
    await _performSync(since: lastSyncTime.value);
  }

  Future<void> manualSync({DateTimeRange? dateRange}) async {
    final permStatus = await _smsReader.requestPermission();
    if (permStatus == SmsPermissionStatus.denied) {
      syncStatus.value = SyncStatus.permissionDenied;
      errorMessage.value = 'SMS permission denied';
      return;
    }
    if (permStatus == SmsPermissionStatus.permanentlyDenied) {
      syncStatus.value = SyncStatus.permissionDenied;
      errorMessage.value = 'SMS permission permanently denied. Enable it in Settings.';
      return;
    }

    await _contacts.load(requestPermission: true);
    final since = dateRange?.start ?? lastSyncTime.value;
    await _performSync(since: since);
  }

  Future<List<Transaction>> scanAndPreview({DateTime? since}) async {
    final permStatus = await _smsReader.requestPermission();
    if (permStatus != SmsPermissionStatus.granted) {
      syncStatus.value = SyncStatus.permissionDenied;
      return [];
    }

    syncStatus.value = SyncStatus.syncing;

    try {
      await _contacts.load(requestPermission: true);
      final messages = await _smsReader.readMessages(since: since);
      totalMessagesScanned.value = messages.length;

      final parsed = _parser.parseAll(messages);
      transactionsFound.value = parsed.length;

      final fingerprints = _storage.getProcessedFingerprints();
      final deduplicated = <Transaction>[];

      for (final txn in parsed) {
        final fp = _fingerprint(txn.rawSms ?? '', txn.date);
        if (!fingerprints.contains(fp)) {
          deduplicated.add(Transaction(
            id: txn.id,
            amount: txn.amount,
            type: txn.type,
            mode: txn.mode,
            channel: txn.channel,
            merchant: _contacts.resolveName(txn.merchant) ?? txn.merchant,
            description: txn.description,
            category: txn.category,
            date: txn.date,
            rawSms: txn.rawSms,
            accountNumber: txn.accountNumber,
            smsFingerprint: fp,
          ));
        }
      }

      syncStatus.value = SyncStatus.idle;
      return deduplicated;
    } catch (e) {
      syncStatus.value = SyncStatus.error;
      errorMessage.value = e.toString();
      return [];
    }
  }

  Future<void> importTransactions(List<Transaction> txns) async {
    final tc = Get.find<TransactionController>();
    final fingerprints = _storage.getProcessedFingerprints();
    final newFingerprints = <String>{};

    final toAdd = <Transaction>[];
    for (final txn in txns) {
      final fp = txn.smsFingerprint ?? _fingerprint(txn.rawSms ?? '', txn.date);
      if (!fingerprints.contains(fp)) {
        toAdd.add(txn);
        newFingerprints.add(fp);
      }
    }

    if (toAdd.isNotEmpty) {
      await tc.addTransactions(toAdd);
      await _storage.addFingerprints(newFingerprints);
    }

    newTransactionsImported.value = toAdd.length;
    await _storage.setLastSyncTime(DateTime.now());
    lastSyncTime.value = DateTime.now();
    syncStatus.value = SyncStatus.done;
  }

  Future<void> _performSync({DateTime? since}) async {
    syncStatus.value = SyncStatus.syncing;
    totalMessagesScanned.value = 0;
    transactionsFound.value = 0;
    newTransactionsImported.value = 0;

    try {
      final messages = await _smsReader.readMessages(since: since);
      totalMessagesScanned.value = messages.length;

      final parsed = _parser.parseAll(messages);
      transactionsFound.value = parsed.length;

      final fingerprints = _storage.getProcessedFingerprints();
      final newFingerprints = <String>{};
      final newTxns = <Transaction>[];

      for (final txn in parsed) {
        final fp = _fingerprint(txn.rawSms ?? '', txn.date);
        if (!fingerprints.contains(fp)) {
          newTxns.add(Transaction(
            id: txn.id,
            amount: txn.amount,
            type: txn.type,
            mode: txn.mode,
            channel: txn.channel,
            merchant: _contacts.resolveName(txn.merchant) ?? txn.merchant,
            description: txn.description,
            category: txn.category,
            date: txn.date,
            rawSms: txn.rawSms,
            accountNumber: txn.accountNumber,
            smsFingerprint: fp,
          ));
          newFingerprints.add(fp);
        }
      }

      if (newTxns.isNotEmpty) {
        final tc = Get.find<TransactionController>();
        await tc.addTransactions(newTxns);
        await _storage.addFingerprints(newFingerprints);
      }

      newTransactionsImported.value = newTxns.length;
      await _storage.setLastSyncTime(DateTime.now());
      lastSyncTime.value = DateTime.now();
      syncStatus.value = SyncStatus.done;
    } catch (e) {
      syncStatus.value = SyncStatus.error;
      errorMessage.value = e.toString();
    }
  }

  String _fingerprint(String body, DateTime date) {
    final input = '$body|${date.millisecondsSinceEpoch}';
    return sha256.convert(utf8.encode(input)).toString();
  }
}
