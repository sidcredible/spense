class AppConstants {
  // Supabase Configuration
  static const String supabaseUrl = 'YOUR_SUPABASE_URL';
  static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
  
  // App Configuration
  static const String appName = 'Spense';
  static const String appVersion = '0.1.0';
  
  // Default Currency
  static const String defaultCurrency = 'INR';
  
  // Expense Categories
  static const List<Map<String, dynamic>> expenseCategories = [
    {'id': 'food', 'name': 'Food & Drinks', 'icon': 'food'},
    {'id': 'transport', 'name': 'Transportation', 'icon': 'transport'},
    {'id': 'shopping', 'name': 'Shopping', 'icon': 'shopping'},
    {'id': 'entertainment', 'name': 'Entertainment', 'icon': 'entertainment'},
    {'id': 'home', 'name': 'Home & Utilities', 'icon': 'home'},
    {'id': 'health', 'name': 'Health', 'icon': 'health'},
    {'id': 'travel', 'name': 'Travel', 'icon': 'travel'},
    {'id': 'education', 'name': 'Education', 'icon': 'education'},
    {'id': 'other', 'name': 'Other', 'icon': 'other'},
  ];
  
  // Local Storage Keys
  static const String storageKeyUser = 'user';
  static const String storageKeySession = 'session';
  static const String storageKeyGroups = 'groups';
  static const String storageKeyExpenses = 'expenses';
  static const String storageKeyContacts = 'contacts';
} 