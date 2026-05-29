import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction.dart';

class TransactionParser {
  static final TransactionParser _instance = TransactionParser._();
  factory TransactionParser() => _instance;
  TransactionParser._();

  static const _uuid = Uuid();

  List<Transaction> parseAll(List<SmsMessage> messages) {
    final results = <Transaction>[];
    for (final sms in messages) {
      final txn = parse(sms);
      if (txn != null) results.add(txn);
    }
    return results;
  }

  Transaction? parse(SmsMessage sms) {
    final body = sms.body ?? '';
    if (body.isEmpty) return null;

    if (_isOtp(body)) return null;
    if (_isPromo(body)) return null;

    final sender = '${sms.sender ?? ''} ${sms.address ?? ''}'.toUpperCase();

    if (sender.contains('HDFCBK')) return _parseHdfc(sms);
    if (sender.contains('SBICRD')) return _parseSbiCard(sms);
    if (sender.contains('AXISBK')) return _parseAxis(sms);

    final addressLower = (sms.address ?? '').toLowerCase();
    if (addressLower.contains('punjab_national_bank')) return _parsePnb(sms);
    if (addressLower.contains('sbi_cards')) return _parseSbiCard(sms);

    return _parseGeneric(sms);
  }

  bool _isOtp(String body) {
    final lower = body.toLowerCase();
    if (lower.contains('otp') || lower.contains('one time password')) {
      final hasTransaction = lower.contains('debited') ||
          lower.contains('credited') ||
          lower.contains('spent');
      if (!hasTransaction) return true;
    }
    return false;
  }

  bool _isPromo(String body) {
    if (body.trimLeft().startsWith('{')) return true;
    final lower = body.toLowerCase();
    if (lower.contains('offer') && lower.contains('cashback') && !lower.contains('debited') && !lower.contains('spent')) {
      return true;
    }
    return false;
  }

  // ── HDFC Bank ──

  Transaction? _parseHdfc(SmsMessage sms) {
    final body = sms.body!;

    // UPI Sent: "Sent Rs.X\nFrom HDFC Bank A/C *NNNN\nTo MERCHANT\nOn DD/MM/YY"
    final sentMatch = RegExp(
      r'Sent\s+Rs\.?([\d,]+(?:\.\d{2})?)\s+From\s+HDFC\s+Bank\s+A/C\s+\*(\d+)\s+To\s+(.+?)\s+On\s+(\d{2}/\d{2}/\d{2})',
      caseSensitive: false,
    ).firstMatch(body);
    if (sentMatch != null) {
      final rawMerchant = sentMatch.group(3)!.trim();
      final merchant = rawMerchant.contains('@')
          ? _extractNameFromVpa(rawMerchant)
          : _normalizeMerchant(rawMerchant);
      return _buildTransaction(
        amount: _parseAmount(sentMatch.group(1)!),
        type: PaymentType.debit,
        mode: PaymentMode.upi,
        channel: 'HDFC Bank',
        merchant: merchant,
        accountNumber: 'XX${sentMatch.group(2)}',
        date: _parseDateDDMMYYSlash(sentMatch.group(4)!) ?? sms.date ?? DateTime.now(),
        rawSms: body,
        smsDate: sms.date,
      );
    }

    // Credit: "Credit Alert! Rs.X credited to HDFC Bank A/c XXNNNN on DD-MM-YY from VPA ..."
    final creditMatch = RegExp(
      r'Rs\.?([\d,]+(?:\.\d{2})?)\s+credited\s+to\s+HDFC\s+Bank\s+A/c\s+(XX\d+)\s+on\s+(\d{2}-\d{2}-\d{2})\s+from\s+VPA\s+(\S+)',
      caseSensitive: false,
    ).firstMatch(body);
    if (creditMatch != null) {
      return _buildTransaction(
        amount: _parseAmount(creditMatch.group(1)!),
        type: PaymentType.credit,
        mode: PaymentMode.upi,
        channel: 'HDFC Bank',
        merchant: _extractNameFromVpa(creditMatch.group(4)!),
        accountNumber: creditMatch.group(2),
        date: _parseDateDDMMYY(creditMatch.group(3)!) ?? sms.date ?? DateTime.now(),
        rawSms: body,
        smsDate: sms.date,
      );
    }

    // CC Spend: "Spent Rs.X On HDFC Bank Card NNNN At MERCHANT On YYYY-MM-DD:HH:MM:SS"
    final ccSpendMatch = RegExp(
      r'Spent\s+Rs\.?([\d,]+(?:\.\d{2})?)\s+On\s+HDFC\s+Bank\s+Card\s+(\d+)\s+At\s+(.+?)\s+On\s+(\d{4}-\d{2}-\d{2}:\d{2}:\d{2}:\d{2})',
      caseSensitive: false,
    ).firstMatch(body);
    if (ccSpendMatch != null) {
      final merchant = ccSpendMatch.group(3)!.trim();
      return _buildTransaction(
        amount: _parseAmount(ccSpendMatch.group(1)!),
        type: PaymentType.debit,
        mode: PaymentMode.card,
        channel: 'HDFC Bank',
        merchant: _normalizeMerchant(merchant),
        accountNumber: 'XX${ccSpendMatch.group(2)}',
        date: _parseDateYMDHMS(ccSpendMatch.group(4)!) ?? sms.date ?? DateTime.now(),
        rawSms: body,
        smsDate: sms.date,
      );
    }

    // Forex debit: "UPDATE: INR X debited from HDFC Bank XXNNNN on DD-MMM-YY. Info: RFX ... USDX@rate"
    final forexMatch = RegExp(
      r'INR\s+([\d,]+(?:\.\d{2})?)\s+debited\s+from\s+HDFC\s+Bank\s+(XX\d+)\s+on\s+(\d{2}-[A-Z]{3}-\d{2}).*?Info:\s*(.+)',
      caseSensitive: false,
    ).firstMatch(body);
    if (forexMatch != null) {
      final info = forexMatch.group(4)!.trim();
      String merchant = 'Foreign Transfer';
      final usdMatch = RegExp(r'USD([\d.]+)').firstMatch(info);
      if (usdMatch != null) {
        merchant = 'Forex (USD ${usdMatch.group(1)})';
      }
      return _buildTransaction(
        amount: _parseAmount(forexMatch.group(1)!),
        type: PaymentType.debit,
        mode: PaymentMode.netBanking,
        channel: 'HDFC Bank',
        merchant: merchant,
        accountNumber: forexMatch.group(2),
        date: _parseDateDDMMMYY(forexMatch.group(3)!) ?? sms.date ?? DateTime.now(),
        rawSms: body,
        smsDate: sms.date,
        category: TransactionCategory.other,
      );
    }

    // General HDFC debit: "INR X debited from HDFC Bank XXNNNN"
    final debitMatch = RegExp(
      r'(?:Rs\.?|INR)\s*([\d,]+(?:\.\d{2})?)\s*debited\s+from\s+.*?(XX\d+)',
      caseSensitive: false,
    ).firstMatch(body);
    if (debitMatch != null) {
      return _buildTransaction(
        amount: _parseAmount(debitMatch.group(1)!),
        type: PaymentType.debit,
        mode: PaymentMode.netBanking,
        channel: 'HDFC Bank',
        accountNumber: debitMatch.group(2),
        date: sms.date ?? DateTime.now(),
        rawSms: body,
        smsDate: sms.date,
      );
    }

    // HDFC credit without VPA
    final creditSimple = RegExp(
      r'(?:Rs\.?|INR)\s*([\d,]+(?:\.\d{2})?)\s*credited',
      caseSensitive: false,
    ).firstMatch(body);
    if (creditSimple != null) {
      return _buildTransaction(
        amount: _parseAmount(creditSimple.group(1)!),
        type: PaymentType.credit,
        mode: PaymentMode.netBanking,
        channel: 'HDFC Bank',
        date: sms.date ?? DateTime.now(),
        rawSms: body,
        smsDate: sms.date,
      );
    }

    return null;
  }

  // ── SBI Card ──

  Transaction? _parseSbiCard(SmsMessage sms) {
    final body = sms.body!;
    final normalized = _normalizePnbUnicode(body);

    // "Rs.X spent on your SBI Credit Card ending NNNN at MERCHANT on DD/MM/YY"
    final spendMatch = RegExp(
      r'Rs\.?([\d,]+(?:\.\d{2})?)\s+spent\s+on\s+(?:your\s+)?SBI\s+Credit\s+Card\s+ending\s+(\d+)\s+at\s+(.+?)\s+on\s+(\d{2}/\d{2}/\d{2})',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (spendMatch != null) {
      return _buildTransaction(
        amount: _parseAmount(spendMatch.group(1)!),
        type: PaymentType.debit,
        mode: PaymentMode.card,
        channel: 'SBI Card',
        merchant: _normalizeMerchant(spendMatch.group(3)!.trim()),
        accountNumber: 'XX${spendMatch.group(2)}',
        date: _parseDateDDMMYYSlash(spendMatch.group(4)!) ?? sms.date ?? DateTime.now(),
        rawSms: body,
        smsDate: sms.date,
      );
    }

    return null;
  }

  // ── PNB ──

  Transaction? _parsePnb(SmsMessage sms) {
    final body = sms.body!;
    final normalized = _normalizePnbUnicode(body);

    // Credit: "a/c XX5323 is credited for INR X on DD-MM-YY ... through UPI"
    final creditMatch = RegExp(
      r'a/c\s+(XX\d+)\s+is\s+credited\s+for\s+INR\s+([\d,]+(?:\.\d{2})?)\s+on\s+(\d{2}-\d{2}-\d{2})',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (creditMatch != null) {
      final mode = normalized.toLowerCase().contains('upi') ? PaymentMode.upi : PaymentMode.netBanking;
      return _buildTransaction(
        amount: _parseAmount(creditMatch.group(2)!),
        type: PaymentType.credit,
        mode: mode,
        channel: 'PNB',
        accountNumber: creditMatch.group(1),
        date: _parseDateDDMMYY(creditMatch.group(3)!) ?? sms.date ?? DateTime.now(),
        rawSms: body,
        smsDate: sms.date,
      );
    }

    // Debit: "Ac XX5323 Debited with Rs.X, DD-MM-YYYY HH:MM:SS"
    final debitMatch = RegExp(
      r'(?:Ac|A/c|a/c)\s+(XX\d+)\s+(?:Debited|debited)\s+with\s+Rs\.?([\d,]+(?:\.\d{2})?),?\s*(\d{2}-\d{2}-\d{4})',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (debitMatch != null) {
      return _buildTransaction(
        amount: _parseAmount(debitMatch.group(2)!),
        type: PaymentType.debit,
        mode: PaymentMode.netBanking,
        channel: 'PNB',
        accountNumber: debitMatch.group(1),
        date: _parseDateDDMMYYYY(debitMatch.group(3)!) ?? sms.date ?? DateTime.now(),
        rawSms: body,
        smsDate: sms.date,
      );
    }

    // PNB UPI debit: "A/c XX5323 debited INR X Dt DD-MM-YY thru UPI"
    final upiDebitMatch = RegExp(
      r'(?:A/c|a/c)\s+(XX\d+)\s+debited\s+INR\s+([\d,]+(?:\.\d{2})?)\s+.*?(\d{2}-\d{2}-\d{2})',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (upiDebitMatch != null) {
      return _buildTransaction(
        amount: _parseAmount(upiDebitMatch.group(2)!),
        type: PaymentType.debit,
        mode: PaymentMode.upi,
        channel: 'PNB',
        accountNumber: upiDebitMatch.group(1),
        date: _parseDateDDMMYY(upiDebitMatch.group(3)!) ?? sms.date ?? DateTime.now(),
        rawSms: body,
        smsDate: sms.date,
      );
    }

    return null;
  }

  // ── Axis Bank ──

  Transaction? _parseAxis(SmsMessage sms) {
    final body = sms.body!;

    // Spend: "Spent INR X\nAxis Bank Card no. XXNNNN\nDD-MM-YY HH:MM:SS IST\nMERCHANT"
    final spendMatch = RegExp(
      r'Spent\s+INR\s+([\d,]+(?:\.\d{2})?)\s*\n\s*Axis\s+Bank\s+Card\s+no\.\s*(XX\d+)\s*\n\s*(\d{2}-\d{2}-\d{2})\s+[\d:]+\s+IST\s*\n\s*(.+?)(?:\n|$)',
      caseSensitive: false,
    ).firstMatch(body);
    if (spendMatch != null) {
      return _buildTransaction(
        amount: _parseAmount(spendMatch.group(1)!),
        type: PaymentType.debit,
        mode: PaymentMode.card,
        channel: 'Axis Bank',
        merchant: _normalizeMerchant(spendMatch.group(4)!.trim()),
        accountNumber: spendMatch.group(2),
        date: _parseDateDDMMYY(spendMatch.group(3)!) ?? sms.date ?? DateTime.now(),
        rawSms: body,
        smsDate: sms.date,
      );
    }

    // Bill auto-debit: "INR X is due for payment on DD-MM-YY towards Axis Bank CC no. XXNNNN ... via auto debit"
    final billMatch = RegExp(
      r'INR\s+([\d,]+(?:\.\d{2})?)\s+is\s+due\s+for\s+payment\s+on\s+(\d{2}-\d{2}-\d{2})\s+towards\s+Axis\s+Bank\s+CC\s+no\.\s*(XX\d+).*?auto\s+debit',
      caseSensitive: false,
    ).firstMatch(body);
    if (billMatch != null) {
      return _buildTransaction(
        amount: _parseAmount(billMatch.group(1)!),
        type: PaymentType.debit,
        mode: PaymentMode.card,
        channel: 'Axis Bank',
        merchant: 'CC Bill Payment',
        accountNumber: billMatch.group(3),
        date: _parseDateDDMMYY(billMatch.group(2)!) ?? sms.date ?? DateTime.now(),
        rawSms: body,
        smsDate: sms.date,
        category: TransactionCategory.bills,
      );
    }

    return null;
  }

  // ── Generic fallback parser ──

  Transaction? _parseGeneric(SmsMessage sms) {
    final body = sms.body!;
    final lower = body.toLowerCase();

    final amountMatch = RegExp(r'(?:Rs\.?|INR)\s*([\d,]+(?:\.\d{2})?)').firstMatch(body);
    if (amountMatch == null) return null;
    final amount = _parseAmount(amountMatch.group(1)!);
    if (amount <= 0) return null;

    final isDebit = lower.contains('debited') || lower.contains('spent') ||
        lower.contains('paid') || lower.contains('withdrawn');
    final isCredit = lower.contains('credited') || lower.contains('received') ||
        lower.contains('refund');
    if (!isDebit && !isCredit) return null;

    PaymentMode mode = PaymentMode.unknown;
    if (lower.contains('upi')) {
      mode = PaymentMode.upi;
    } else if (lower.contains('card') || lower.contains('pos')) {
      mode = PaymentMode.card;
    } else if (lower.contains('neft') || lower.contains('imps') || lower.contains('rtgs')) {
      mode = PaymentMode.netBanking;
    } else if (lower.contains('wallet') || lower.contains('paytm')) {
      mode = PaymentMode.wallet;
    }

    String? merchant;
    final toMatch = RegExp(r'(?:to|at|for)\s+([A-Za-z][A-Za-z0-9\s&]+)').firstMatch(body);
    if (toMatch != null) {
      merchant = _normalizeMerchant(toMatch.group(1)!.trim());
    }

    return _buildTransaction(
      amount: amount,
      type: isCredit ? PaymentType.credit : PaymentType.debit,
      mode: mode,
      merchant: merchant,
      date: sms.date ?? DateTime.now(),
      rawSms: body,
      smsDate: sms.date,
    );
  }

  // ── Merchant normalization ──

  static final _merchantMap = <RegExp, String>{
    RegExp(r'PYU\*Swiggy|WWW\.?SWIGGY\.?IN|Swiggy\s*Limi|swiggy', caseSensitive: false): 'Swiggy',
    RegExp(r'ZOMATO\s*LIMITED|ZOMATOLIMITED|ZOMATO\s*LIM|zomato', caseSensitive: false): 'Zomato',
    RegExp(r'MYNTRA\s*DESI|Myntra\s*Des|myntra', caseSensitive: false): 'Myntra',
    RegExp(r'TATA1MG|TATA\s*1MG\s*HEA', caseSensitive: false): 'Tata 1mg',
    RegExp(r'AMAZON\s*PAY|AMAZON', caseSensitive: false): 'Amazon',
    RegExp(r'MEESHO\s*TECHNOLOGIES|MEESHOTECHNOLOGIESPRIVA', caseSensitive: false): 'Meesho',
    RegExp(r'URBANCLAPT|URBAN\s*CLAP', caseSensitive: false): 'Urban Company',
    RegExp(r'RAZ\s*Amul|RAZAMUL|AMUL', caseSensitive: false): 'Amul',
    RegExp(r'FLIPKART', caseSensitive: false): 'Flipkart',
    RegExp(r'BIGBASKET|BIG\s*BASKET', caseSensitive: false): 'BigBasket',
    RegExp(r'BLINKIT|GROFERS', caseSensitive: false): 'Blinkit',
    RegExp(r'NETFLIX', caseSensitive: false): 'Netflix',
    RegExp(r'SPOTIFY', caseSensitive: false): 'Spotify',
    RegExp(r'HOTSTAR|JIOHOTSTAR|JIO\s*HOTSTAR', caseSensitive: false): 'JioHotstar',
    RegExp(r'UBER', caseSensitive: false): 'Uber',
    RegExp(r'OLA\b', caseSensitive: false): 'Ola',
    RegExp(r'INSTAMART', caseSensitive: false): 'Swiggy Instamart',
    RegExp(r'APOLLO\s*PHARMACY|APOLLO\s*PHARMA', caseSensitive: false): 'Apollo Pharmacy',
    RegExp(r'HP\s*PETROL|INDIAN\s*OIL|BHARAT\s*PETROLEUM', caseSensitive: false): 'Fuel',
    RegExp(r'IRCTC', caseSensitive: false): 'IRCTC',
    RegExp(r'CLEARTRIP', caseSensitive: false): 'Cleartrip',
    RegExp(r'MAKEMYTRIP|MMT', caseSensitive: false): 'MakeMyTrip',
    RegExp(r'PVR\s*INOX|PVR|INOX', caseSensitive: false): 'PVR Inox',
    RegExp(r'\bJIO\b|RELIANCE\s*JIO', caseSensitive: false): 'Jio',
    RegExp(r'DR\s*FUELS?', caseSensitive: false): 'Fuel',
    RegExp(r'IBIBOGROUP|GOIBIBO', caseSensitive: false): 'Goibibo',
    RegExp(r'OPURE\s*FOODS?', caseSensitive: false): 'Opure Foods',
  };

  static String _normalizeMerchant(String raw) {
    final trimmed = raw.trim();
    for (final entry in _merchantMap.entries) {
      if (entry.key.hasMatch(trimmed)) return entry.value;
    }
    return _titleCase(trimmed);
  }

  static String _titleCase(String s) {
    if (s.isEmpty) return s;
    return s.split(RegExp(r'\s+')).map((w) {
      if (w.isEmpty) return w;
      if (w.length <= 2) return w.toUpperCase();
      return '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}';
    }).join(' ');
  }

  // ── Auto-categorization ──

  static TransactionCategory _categorize(String? merchant) {
    if (merchant == null) return TransactionCategory.other;
    final m = merchant.toLowerCase();

    const categoryKeywords = <TransactionCategory, List<String>>{
      TransactionCategory.food: ['swiggy', 'zomato', 'starbucks', 'mcdonald', 'domino', 'kfc', 'restaurant', 'café', 'cafe', 'food', 'biryani', 'pizza'],
      TransactionCategory.shopping: ['amazon', 'flipkart', 'myntra', 'meesho', 'ajio', 'nykaa', 'shopping'],
      TransactionCategory.transport: ['uber', 'ola', 'rapido', 'metro', 'irctc'],
      TransactionCategory.fuel: ['fuel', 'petrol', 'diesel', 'dr fuels', 'hp petrol', 'indian oil', 'bharat petroleum', 'iocl', 'bpcl', 'hpcl'],
      TransactionCategory.subscriptions: ['netflix', 'spotify', 'prime', 'hotstar', 'jiohotstar', 'youtube', 'subscription'],
      TransactionCategory.groceries: ['bigbasket', 'blinkit', 'instamart', 'grofers', 'grocery', 'amul', 'dmart'],
      TransactionCategory.health: ['1mg', 'tata 1mg', 'apollo', 'pharma', 'medical', 'hospital', 'clinic', 'health'],
      TransactionCategory.travel: ['cleartrip', 'makemytrip', 'goibibo', 'yatra', 'flight', 'hotel', 'travel'],
      TransactionCategory.bills: ['bill', 'bbps', 'electricity', 'water', 'gas', 'recharge', 'cc bill', 'urban company', 'jio'],
      TransactionCategory.entertainment: ['pvr', 'inox', 'cinema', 'movie', 'bookmyshow'],
    };

    for (final entry in categoryKeywords.entries) {
      if (entry.value.any((k) => m.contains(k))) {
        return entry.key;
      }
    }

    return TransactionCategory.other;
  }

  // ── Build transaction helper ──

  Transaction _buildTransaction({
    required double amount,
    required PaymentType type,
    required PaymentMode mode,
    String? channel,
    String? merchant,
    String? accountNumber,
    required DateTime date,
    required String rawSms,
    DateTime? smsDate,
    TransactionCategory? category,
  }) {
    return Transaction(
      id: _uuid.v4(),
      amount: amount,
      type: type,
      mode: mode,
      channel: channel,
      merchant: merchant,
      category: category ?? _categorize(merchant),
      date: _withTime(date, smsDate),
      rawSms: rawSms,
      accountNumber: accountNumber,
    );
  }

  /// Bank SMS bodies usually carry only the date (no time), so the parsed
  /// `date` lands at midnight. The SMS arrives within seconds of the
  /// transaction, so we keep the day from the body but take the time-of-day
  /// from the message's received timestamp. If the body already had a time
  /// (non-midnight) or there's no SMS timestamp, we leave it untouched.
  static DateTime _withTime(DateTime date, DateTime? smsDate) {
    if (smsDate == null) return date;
    final bodyHasTime =
        date.hour != 0 || date.minute != 0 || date.second != 0;
    if (bodyHasTime) return date;
    return DateTime(
      date.year,
      date.month,
      date.day,
      smsDate.hour,
      smsDate.minute,
      smsDate.second,
    );
  }

  // ── PNB unicode normalization ──
  // PNB sends SMS with Unicode Mathematical Alphanumeric Symbols
  // (U+1D400-1D7FF range mapped to Latin letters/digits)

  static String _normalizePnbUnicode(String text) {
    final buffer = StringBuffer();
    final runes = text.runes.toList();
    for (final rune in runes) {
      final mapped = _mapMathAlphanumeric(rune);
      if (mapped != null) {
        buffer.writeCharCode(mapped);
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  static int? _mapMathAlphanumeric(int cp) {
    // Bold: A-Z at U+1D400, a-z at U+1D41A
    if (cp >= 0x1D400 && cp <= 0x1D419) return cp - 0x1D400 + 0x41; // A-Z
    if (cp >= 0x1D41A && cp <= 0x1D433) return cp - 0x1D41A + 0x61; // a-z
    // Italic: A-Z at U+1D434, a-z at U+1D44E
    if (cp >= 0x1D434 && cp <= 0x1D44D) return cp - 0x1D434 + 0x41;
    if (cp >= 0x1D44E && cp <= 0x1D467) return cp - 0x1D44E + 0x61;
    // Bold Italic: A-Z at U+1D468, a-z at U+1D482
    if (cp >= 0x1D468 && cp <= 0x1D481) return cp - 0x1D468 + 0x41;
    if (cp >= 0x1D482 && cp <= 0x1D49B) return cp - 0x1D482 + 0x61;
    // Sans-serif: A-Z at U+1D5A0, a-z at U+1D5BA
    if (cp >= 0x1D5A0 && cp <= 0x1D5B9) return cp - 0x1D5A0 + 0x41;
    if (cp >= 0x1D5BA && cp <= 0x1D5D3) return cp - 0x1D5BA + 0x61;
    // Sans-serif Bold: A-Z at U+1D5D4, a-z at U+1D5EE
    if (cp >= 0x1D5D4 && cp <= 0x1D5ED) return cp - 0x1D5D4 + 0x41;
    if (cp >= 0x1D5EE && cp <= 0x1D607) return cp - 0x1D5EE + 0x61;
    // Sans-serif Italic: A-Z at U+1D608, a-z at U+1D622
    if (cp >= 0x1D608 && cp <= 0x1D621) return cp - 0x1D608 + 0x41;
    if (cp >= 0x1D622 && cp <= 0x1D63B) return cp - 0x1D622 + 0x61;
    // Bold digits: 0-9 at U+1D7CE
    if (cp >= 0x1D7CE && cp <= 0x1D7D7) return cp - 0x1D7CE + 0x30;
    // Sans-serif digits: 0-9 at U+1D7E2
    if (cp >= 0x1D7E2 && cp <= 0x1D7EB) return cp - 0x1D7E2 + 0x30;
    // Sans-serif Bold digits: 0-9 at U+1D7EC
    if (cp >= 0x1D7EC && cp <= 0x1D7F5) return cp - 0x1D7EC + 0x30;
    // Monospace digits: 0-9 at U+1D7F6
    if (cp >= 0x1D7F6 && cp <= 0x1D7FF) return cp - 0x1D7F6 + 0x30;
    return null;
  }

  // ── Date parsing ──

  static double _parseAmount(String raw) {
    return double.tryParse(raw.replaceAll(',', '')) ?? 0;
  }

  static DateTime? _parseDateDDMMYY(String s) {
    // "23-03-26" or "23-03-26"
    final match = RegExp(r'(\d{2})-(\d{2})-(\d{2})').firstMatch(s);
    if (match == null) return null;
    final d = int.tryParse(match.group(1)!);
    final m = int.tryParse(match.group(2)!);
    final y = int.tryParse(match.group(3)!);
    if (d == null || m == null || y == null) return null;
    return DateTime(2000 + y, m, d);
  }

  static DateTime? _parseDateDDMMYYSlash(String s) {
    // "26/01/26"
    final match = RegExp(r'(\d{2})/(\d{2})/(\d{2})').firstMatch(s);
    if (match == null) return null;
    final d = int.tryParse(match.group(1)!);
    final m = int.tryParse(match.group(2)!);
    final y = int.tryParse(match.group(3)!);
    if (d == null || m == null || y == null) return null;
    return DateTime(2000 + y, m, d);
  }

  static DateTime? _parseDateDDMMYYYY(String s) {
    // "25-01-2026"
    final match = RegExp(r'(\d{2})-(\d{2})-(\d{4})').firstMatch(s);
    if (match == null) return null;
    final d = int.tryParse(match.group(1)!);
    final m = int.tryParse(match.group(2)!);
    final y = int.tryParse(match.group(3)!);
    if (d == null || m == null || y == null) return null;
    return DateTime(y, m, d);
  }

  static DateTime? _parseDateYMDHMS(String s) {
    // "2026-03-23:22:17:23"
    final match = RegExp(r'(\d{4})-(\d{2})-(\d{2}):(\d{2}):(\d{2}):(\d{2})').firstMatch(s);
    if (match == null) return null;
    return DateTime(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
      int.parse(match.group(4)!),
      int.parse(match.group(5)!),
      int.parse(match.group(6)!),
    );
  }

  static DateTime? _parseDateDDMMMYY(String s) {
    // "27-MAR-26"
    const months = {
      'JAN': 1, 'FEB': 2, 'MAR': 3, 'APR': 4, 'MAY': 5, 'JUN': 6,
      'JUL': 7, 'AUG': 8, 'SEP': 9, 'OCT': 10, 'NOV': 11, 'DEC': 12,
    };
    final match = RegExp(r'(\d{2})-([A-Za-z]{3})-(\d{2})').firstMatch(s);
    if (match == null) return null;
    final d = int.tryParse(match.group(1)!);
    final m = months[match.group(2)!.toUpperCase()];
    final y = int.tryParse(match.group(3)!);
    if (d == null || m == null || y == null) return null;
    return DateTime(2000 + y, m, d);
  }

  static String _extractNameFromVpa(String vpa) {
    // "kpsri98@okaxis" → "kpsri98"
    final parts = vpa.split('@');
    final handle = parts.first;
    // Remove trailing digits to get a cleaner name
    final cleaned = handle.replaceAll(RegExp(r'[\d._-]+$'), '');
    if (cleaned.isEmpty) return handle;
    return _titleCase(cleaned);
  }
}
