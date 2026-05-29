import 'package:flutter/foundation.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';

/// Loads the device contacts into a phone-number -> name lookup so that
/// person-to-person payments (which arrive as a phone number or a
/// phone-based UPI VPA) can be shown with the contact's name instead.
class ContactService {
  static final ContactService _instance = ContactService._();
  factory ContactService() => _instance;
  ContactService._();

  final Map<String, String> _phoneToName = {};
  bool _loaded = false;

  bool get isLoaded => _loaded;
  bool get hasContacts => _phoneToName.isNotEmpty;

  Future<bool> hasPermission() async => Permission.contacts.isGranted;

  /// Loads contacts into the lookup map. When [requestPermission] is true the
  /// OS permission prompt is shown if needed; otherwise it loads silently only
  /// when permission was already granted.
  Future<void> load({bool requestPermission = false}) async {
    try {
      final granted = requestPermission
          ? await FlutterContacts.requestPermission(readonly: true)
          : await Permission.contacts.isGranted;
      if (!granted) return;

      final contacts = await FlutterContacts.getContacts(withProperties: true);
      _phoneToName.clear();
      for (final c in contacts) {
        final name = c.displayName.trim();
        if (name.isEmpty) continue;
        for (final phone in c.phones) {
          final key = _normalize(phone.number);
          if (key != null) {
            _phoneToName.putIfAbsent(key, () => name);
          }
        }
      }
      _loaded = true;
    } catch (e) {
      debugPrint('ContactService.load failed: $e');
    }
  }

  /// Returns the contact name for a parsed payee string when it looks like a
  /// phone number or phone-based VPA (e.g. "9876543210" or
  /// "9876543210@okhdfcbank"). Returns null when there's nothing to resolve,
  /// so callers keep the original merchant text.
  String? resolveName(String? payee) {
    if (payee == null || _phoneToName.isEmpty) return null;
    final local = payee.contains('@') ? payee.split('@').first : payee;
    final key = _normalize(local);
    if (key == null) return null;
    return _phoneToName[key];
  }

  /// Last 10 digits of a number, or null if there aren't enough digits to be
  /// an Indian mobile number.
  static String? _normalize(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) return null;
    return digits.substring(digits.length - 10);
  }
}
