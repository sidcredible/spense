import 'package:get/get.dart';
import '../models/transaction.dart';

class TransactionController extends GetxController {
  final RxList<Transaction> transactions = <Transaction>[].obs;
  final RxDouble weeklySpending = 0.0.obs;
  final RxDouble lastWeekSpending = 0.0.obs;

  @override
  void onInit() {
    super.onInit();
    _loadMockData();
  }

  void _loadMockData() {
    final now = DateTime.now();
    transactions.value = [
      Transaction(
        id: 't1',
        amount: 480,
        type: PaymentType.debit,
        mode: PaymentMode.upi,
        channel: 'GPay',
        merchant: 'Zomato',
        category: TransactionCategory.food,
        date: now.subtract(const Duration(hours: 1)),
      ),
      Transaction(
        id: 't2',
        amount: 230,
        type: PaymentType.debit,
        mode: PaymentMode.upi,
        channel: 'PhonePe',
        merchant: 'Uber',
        category: TransactionCategory.transport,
        date: now.subtract(const Duration(hours: 4)),
      ),
      Transaction(
        id: 't3',
        amount: 1299,
        type: PaymentType.debit,
        mode: PaymentMode.card,
        channel: 'HDFC',
        merchant: 'Amazon',
        category: TransactionCategory.shopping,
        date: now.subtract(const Duration(hours: 8)),
      ),
      Transaction(
        id: 't4',
        amount: 320,
        type: PaymentType.debit,
        mode: PaymentMode.upi,
        channel: 'GPay',
        merchant: 'Swiggy',
        category: TransactionCategory.food,
        date: now.subtract(const Duration(days: 1, hours: 2)),
      ),
      Transaction(
        id: 't5',
        amount: 649,
        type: PaymentType.debit,
        mode: PaymentMode.card,
        channel: 'SBI',
        merchant: 'Netflix',
        category: TransactionCategory.subscriptions,
        date: now.subtract(const Duration(days: 1, hours: 10)),
      ),
      Transaction(
        id: 't6',
        amount: 890,
        type: PaymentType.debit,
        mode: PaymentMode.upi,
        channel: 'Paytm',
        merchant: 'Reliance Fresh',
        category: TransactionCategory.groceries,
        date: now.subtract(const Duration(days: 2)),
      ),
      Transaction(
        id: 't7',
        amount: 2000,
        type: PaymentType.debit,
        mode: PaymentMode.card,
        channel: 'HDFC',
        merchant: 'HP Petrol',
        category: TransactionCategory.transport,
        date: now.subtract(const Duration(days: 2, hours: 5)),
      ),
      Transaction(
        id: 't8',
        amount: 45000,
        type: PaymentType.credit,
        mode: PaymentMode.netBanking,
        channel: 'HDFC',
        merchant: 'Salary',
        description: 'Monthly Salary',
        category: TransactionCategory.salary,
        date: now.subtract(const Duration(days: 3)),
      ),
      Transaction(
        id: 't9',
        amount: 350,
        type: PaymentType.debit,
        mode: PaymentMode.upi,
        channel: 'GPay',
        merchant: 'Starbucks',
        category: TransactionCategory.food,
        date: now.subtract(const Duration(days: 3, hours: 3)),
      ),
      Transaction(
        id: 't10',
        amount: 1500,
        type: PaymentType.debit,
        mode: PaymentMode.upi,
        channel: 'PhonePe',
        merchant: 'Apollo Pharmacy',
        category: TransactionCategory.health,
        date: now.subtract(const Duration(days: 4)),
      ),
      Transaction(
        id: 't11',
        amount: 199,
        type: PaymentType.debit,
        mode: PaymentMode.card,
        channel: 'ICICI',
        merchant: 'Spotify',
        category: TransactionCategory.subscriptions,
        date: now.subtract(const Duration(days: 5)),
      ),
      Transaction(
        id: 't12',
        amount: 2400,
        type: PaymentType.debit,
        mode: PaymentMode.upi,
        channel: 'GPay',
        merchant: 'The Bistro',
        description: 'Dinner',
        category: TransactionCategory.food,
        date: now.subtract(const Duration(days: 5, hours: 6)),
        isSplit: true,
      ),
    ];

    _recalculate();
  }

  void _recalculate() {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfLastWeek = startOfWeek.subtract(const Duration(days: 7));

    double thisWeek = 0;
    double lastWeek = 0;

    for (final t in transactions) {
      if (t.type != PaymentType.debit) continue;
      if (t.date.isAfter(startOfWeek)) {
        thisWeek += t.amount;
      } else if (t.date.isAfter(startOfLastWeek)) {
        lastWeek += t.amount;
      }
    }

    weeklySpending.value = thisWeek;
    lastWeekSpending.value = lastWeek > 0 ? lastWeek : 5100;
  }

  List<Transaction> get recentTransactions => transactions.take(5).toList();

  List<Transaction> getByCategory(TransactionCategory? category) {
    if (category == null) return transactions;
    return transactions.where((t) => t.category == category).toList();
  }

  double get totalDebits => transactions
      .where((t) => t.type == PaymentType.debit)
      .fold(0.0, (sum, t) => sum + t.amount);

  Map<TransactionCategory, double> get categoryBreakdown {
    final map = <TransactionCategory, double>{};
    for (final t in transactions.where((t) => t.type == PaymentType.debit)) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    return map;
  }
}
