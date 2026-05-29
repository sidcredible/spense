import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';

class SmsReaderService {
  static final SmsReaderService _instance = SmsReaderService._();
  factory SmsReaderService() => _instance;
  SmsReaderService._();

  final SmsQuery _query = SmsQuery();

  static const _bankSenderPatterns = [
    'HDFCBK',
    'SBICRD',
    'AXISBK',
    'PNBSMS',
    'SBIBNK',
    'ICICIB',
    'KOTAKB',
    'BOIIND',
    'CANBNK',
    'IABORB',
  ];

  static const _rcsBankDomains = [
    'punjab_national_bank',
    'sbi_cards_and_payment_services',
  ];

  Future<SmsPermissionStatus> requestPermission() async {
    final status = await Permission.sms.status;
    if (status.isGranted) return SmsPermissionStatus.granted;
    if (status.isPermanentlyDenied) return SmsPermissionStatus.permanentlyDenied;

    final result = await Permission.sms.request();
    if (result.isGranted) return SmsPermissionStatus.granted;
    if (result.isPermanentlyDenied) return SmsPermissionStatus.permanentlyDenied;
    return SmsPermissionStatus.denied;
  }

  Future<bool> hasPermission() async {
    return (await Permission.sms.status).isGranted;
  }

  Future<List<SmsMessage>> readMessages({DateTime? since, int? count}) async {
    final hasAccess = await hasPermission();
    if (!hasAccess) return [];

    final messages = await _query.querySms(
      kinds: [SmsQueryKind.inbox],
      count: count ?? 5000,
    );

    var filtered = messages.where(_isBankMessage).toList();

    if (since != null) {
      filtered = filtered.where((m) {
        final date = m.date;
        return date != null && date.isAfter(since);
      }).toList();
    }

    filtered.sort((a, b) {
      final dateA = a.date ?? DateTime(2000);
      final dateB = b.date ?? DateTime(2000);
      return dateB.compareTo(dateA);
    });

    return filtered;
  }

  bool _isBankMessage(SmsMessage message) {
    final sender = message.sender?.toUpperCase() ?? '';
    final address = message.address?.toUpperCase() ?? '';
    final combined = '$sender $address';

    for (final pattern in _bankSenderPatterns) {
      if (combined.contains(pattern)) return true;
    }

    final body = message.body ?? '';
    final addressLower = (message.address ?? '').toLowerCase();
    for (final domain in _rcsBankDomains) {
      if (addressLower.contains(domain)) return true;
    }

    if (body.startsWith('{')) return false;

    return false;
  }
}

enum SmsPermissionStatus { granted, denied, permanentlyDenied }
