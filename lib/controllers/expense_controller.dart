import 'package:get/get.dart';
import '../models/expense.dart';

class ExpenseController extends GetxController {
  final RxList<Expense> expenses = <Expense>[].obs;
  final RxBool isLoading = false.obs;
}
