import 'package:flutter/material.dart';

enum PaymentMode { upi, card, wallet, netBanking, cash, unknown }

enum PaymentType { debit, credit, transfer, refund }

enum TransactionCategory {
  food,
  transport,
  shopping,
  entertainment,
  bills,
  groceries,
  health,
  travel,
  education,
  subscriptions,
  salary,
  other,
}

extension PaymentModeDisplay on PaymentMode {
  String get label {
    switch (this) {
      case PaymentMode.upi: return 'UPI';
      case PaymentMode.card: return 'Card';
      case PaymentMode.wallet: return 'Wallet';
      case PaymentMode.netBanking: return 'Net Banking';
      case PaymentMode.cash: return 'Cash';
      case PaymentMode.unknown: return 'Unknown';
    }
  }

  IconData get icon {
    switch (this) {
      case PaymentMode.upi: return Icons.phone_android_rounded;
      case PaymentMode.card: return Icons.credit_card_rounded;
      case PaymentMode.wallet: return Icons.account_balance_wallet_rounded;
      case PaymentMode.netBanking: return Icons.account_balance_rounded;
      case PaymentMode.cash: return Icons.payments_rounded;
      case PaymentMode.unknown: return Icons.help_outline_rounded;
    }
  }
}

extension PaymentTypeDisplay on PaymentType {
  String get label {
    switch (this) {
      case PaymentType.debit: return 'Debit';
      case PaymentType.credit: return 'Credit';
      case PaymentType.transfer: return 'Transfer';
      case PaymentType.refund: return 'Refund';
    }
  }

  bool get isOutgoing => this == PaymentType.debit || this == PaymentType.transfer;
}

extension TransactionCategoryDisplay on TransactionCategory {
  String get label {
    switch (this) {
      case TransactionCategory.food: return 'Food & Dining';
      case TransactionCategory.transport: return 'Transport';
      case TransactionCategory.shopping: return 'Shopping';
      case TransactionCategory.entertainment: return 'Entertainment';
      case TransactionCategory.bills: return 'Bills & Utilities';
      case TransactionCategory.groceries: return 'Groceries';
      case TransactionCategory.health: return 'Health';
      case TransactionCategory.travel: return 'Travel';
      case TransactionCategory.education: return 'Education';
      case TransactionCategory.subscriptions: return 'Subscriptions';
      case TransactionCategory.salary: return 'Salary';
      case TransactionCategory.other: return 'Other';
    }
  }

  IconData get icon {
    switch (this) {
      case TransactionCategory.food: return Icons.restaurant_rounded;
      case TransactionCategory.transport: return Icons.directions_car_rounded;
      case TransactionCategory.shopping: return Icons.shopping_bag_rounded;
      case TransactionCategory.entertainment: return Icons.movie_rounded;
      case TransactionCategory.bills: return Icons.receipt_long_rounded;
      case TransactionCategory.groceries: return Icons.local_grocery_store_rounded;
      case TransactionCategory.health: return Icons.local_hospital_rounded;
      case TransactionCategory.travel: return Icons.flight_rounded;
      case TransactionCategory.education: return Icons.school_rounded;
      case TransactionCategory.subscriptions: return Icons.subscriptions_rounded;
      case TransactionCategory.salary: return Icons.account_balance_wallet_rounded;
      case TransactionCategory.other: return Icons.more_horiz_rounded;
    }
  }

  Color get color {
    switch (this) {
      case TransactionCategory.food: return const Color(0xFFF97316);
      case TransactionCategory.transport: return const Color(0xFF3B82F6);
      case TransactionCategory.shopping: return const Color(0xFFA855F7);
      case TransactionCategory.entertainment: return const Color(0xFFEC4899);
      case TransactionCategory.bills: return const Color(0xFF64748B);
      case TransactionCategory.groceries: return const Color(0xFF22C55E);
      case TransactionCategory.health: return const Color(0xFFEF4444);
      case TransactionCategory.travel: return const Color(0xFF06B6D4);
      case TransactionCategory.education: return const Color(0xFF8B5CF6);
      case TransactionCategory.subscriptions: return const Color(0xFFF59E0B);
      case TransactionCategory.salary: return const Color(0xFF10B981);
      case TransactionCategory.other: return const Color(0xFF94A3B8);
    }
  }
}

class Transaction {
  final String id;
  final double amount;
  final PaymentType type;
  final PaymentMode mode;
  final String? channel;
  final String? merchant;
  final String? description;
  final TransactionCategory category;
  final DateTime date;
  final String? rawSms;
  final String? accountNumber;
  final bool isSplit;
  final String? splitGroupId;

  const Transaction({
    required this.id,
    required this.amount,
    required this.type,
    required this.mode,
    this.channel,
    this.merchant,
    this.description,
    required this.category,
    required this.date,
    this.rawSms,
    this.accountNumber,
    this.isSplit = false,
    this.splitGroupId,
  });

  String get displayName => merchant ?? description ?? category.label;

  Transaction copyWith({
    double? amount,
    PaymentType? type,
    PaymentMode? mode,
    String? channel,
    String? merchant,
    String? description,
    TransactionCategory? category,
    DateTime? date,
    bool? isSplit,
    String? splitGroupId,
  }) {
    return Transaction(
      id: id,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      mode: mode ?? this.mode,
      channel: channel ?? this.channel,
      merchant: merchant ?? this.merchant,
      description: description ?? this.description,
      category: category ?? this.category,
      date: date ?? this.date,
      rawSms: rawSms,
      accountNumber: accountNumber,
      isSplit: isSplit ?? this.isSplit,
      splitGroupId: splitGroupId ?? this.splitGroupId,
    );
  }
}
