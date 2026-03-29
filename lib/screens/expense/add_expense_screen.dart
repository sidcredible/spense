import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/group_controller.dart';
import '../../controllers/expense_controller.dart';
import '../../models/group.dart';
import '../../utils/constants.dart';
import '../../utils/theme.dart';

class AddExpenseScreen extends StatefulWidget {
  final String? groupId;
  
  const AddExpenseScreen({Key? key, this.groupId}) : super(key: key);

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  
  final _authController = Get.find<AuthController>();
  final _groupController = Get.find<GroupController>();
  final _expenseController = Get.find<ExpenseController>();
  
  String _categoryId = AppConstants.expenseCategories.first['id'] as String;
  DateTime _date = DateTime.now();
  String? _selectedGroupId;
  String? _paidByUserId;
  
  // Split method
  String _splitMethod = 'equal'; // equal, unequal, percentage, shares
  
  // For custom split amounts
  final Map<String, double> _customSplitAmounts = {};
  final Map<String, int> _customSplitShares = {};
  final Map<String, double> _customSplitPercentages = {};
  
  @override
  void initState() {
    super.initState();
    
    // Set initial values
    _selectedGroupId = widget.groupId ?? _groupController.selectedGroup.value?.id;
    _paidByUserId = _authController.currentUser.value?.id;
    
    // Initialize split data if group is selected
    _initializeSplitData();
  }
  
  void _initializeSplitData() {
    if (_selectedGroupId != null) {
      final group = _groupController.groups.firstWhere(
        (g) => g.id == _selectedGroupId,
        orElse: () => Group(
          id: '',
          name: '',
          memberIds: [],
          createdByUserId: '',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
      
      // Initialize share and percentage maps
      for (var memberId in group.memberIds) {
        _customSplitShares[memberId] = 1; // Default 1 share each
        _customSplitPercentages[memberId] = 1 / group.memberIds.length * 100; // Equal percentage
      }
    }
  }
  
  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }
  
  // Calculate split amounts based on the selected method
  Map<String, double> _calculateSplits() {
    if (_selectedGroupId == null) return {};
    
    final group = _groupController.groups.firstWhere(
      (g) => g.id == _selectedGroupId,
      orElse: () => Group(
        id: '',
        name: '',
        memberIds: [],
        createdByUserId: '',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
    
    final amount = double.tryParse(_amountController.text) ?? 0;
    final Map<String, double> splits = {};
    
    switch (_splitMethod) {
      case 'equal':
        final perPersonAmount = amount / group.memberIds.length;
        for (var memberId in group.memberIds) {
          splits[memberId] = perPersonAmount;
        }
        break;
        
      case 'unequal':
        _customSplitAmounts.forEach((memberId, splitAmount) {
          splits[memberId] = splitAmount;
        });
        break;
        
      case 'percentage':
        _customSplitPercentages.forEach((memberId, percentage) {
          splits[memberId] = amount * percentage / 100;
        });
        break;
        
      case 'shares':
        final int totalShares = _customSplitShares.values.fold(0, (sum, shares) => sum + shares);
        final perShareAmount = amount / totalShares;
        
        _customSplitShares.forEach((memberId, shares) {
          splits[memberId] = perShareAmount * shares;
        });
        break;
    }
    
    return splits;
  }
  
  // Save the expense
  Future<void> _saveExpense() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    if (_selectedGroupId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a group')),
      );
      return;
    }
    
    if (_paidByUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select who paid')),
      );
      return;
    }
    
    final description = _descriptionController.text.trim();
    final amount = double.tryParse(_amountController.text) ?? 0;
    
    // Calculate splits
    final splits = _calculateSplits();
    
    // Create expense
    final success = await _expenseController.createExpense(
      description: description,
      amount: amount,
      date: _date,
      categoryId: _categoryId,
      groupId: _selectedGroupId!,
      paidByUserId: _paidByUserId!,
      splits: splits,
    );
    
    if (success) {
      Get.back(result: true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_expenseController.errorMessage.value)),
      );
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Expense'),
      ),
      body: Obx(() {
        return Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Description
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'E.g., Dinner, Movie tickets, etc.',
                    prefixIcon: Icon(Icons.description),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a description';
                    }
                    return null;
                  },
                ),
                
                const SizedBox(height: 16),
                
                // Amount
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    hintText: '0.00',
                    prefixIcon: Icon(Icons.currency_rupee),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter an amount';
                    }
                    
                    final amount = double.tryParse(value);
                    if (amount == null || amount <= 0) {
                      return 'Please enter a valid amount';
                    }
                    
                    return null;
                  },
                ),
                
                const SizedBox(height: 16),
                
                // Date
                ListTile(
                  leading: const Icon(Icons.calendar_today),
                  title: const Text('Date'),
                  subtitle: Text(DateFormat('MMM d, yyyy').format(_date)),
                  onTap: () async {
                    final selectedDate = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 1)),
                    );
                    
                    if (selectedDate != null) {
                      setState(() {
                        _date = selectedDate;
                      });
                    }
                  },
                ),
                
                const SizedBox(height: 16),
                
                // Category
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    prefixIcon: Icon(Icons.category),
                  ),
                  value: _categoryId,
                  items: AppConstants.expenseCategories.map((category) {
                    return DropdownMenuItem<String>(
                      value: category['id'] as String,
                      child: Text(category['name'] as String),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _categoryId = value;
                      });
                    }
                  },
                ),
                
                const SizedBox(height: 16),
                
                // Group Selection
                if (_groupController.groups.isNotEmpty)
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Group',
                      prefixIcon: Icon(Icons.group),
                    ),
                    value: _selectedGroupId,
                    items: _groupController.groups.map((group) {
                      return DropdownMenuItem<String>(
                        value: group.id,
                        child: Text(group.name),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedGroupId = value;
                          _initializeSplitData();
                        });
                      }
                    },
                  ),
                
                const SizedBox(height: 16),
                
                // Paid By Selection
                if (_selectedGroupId != null)
                  _buildPaidBySection(),
                
                const SizedBox(height: 24),
                
                // Split Method Selection
                if (_selectedGroupId != null)
                  _buildSplitMethodSection(),
                
                const SizedBox(height: 32),
                
                // Save Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _expenseController.isLoading.value ? null : _saveExpense,
                    child: _expenseController.isLoading.value
                        ? const CircularProgressIndicator()
                        : const Text('SAVE EXPENSE'),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
  
  Widget _buildPaidBySection() {
    final group = _groupController.groups.firstWhere(
      (g) => g.id == _selectedGroupId,
      orElse: () => Group(
        id: '',
        name: '',
        memberIds: [],
        createdByUserId: '',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Paid by',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: group.memberIds.map((memberId) {
            final isCurrentUser = memberId == _authController.currentUser.value?.id;
            final name = isCurrentUser 
                ? 'You'
                : 'User $memberId'; // In a real app, fetch user names
            
            return ChoiceChip(
              label: Text(name),
              selected: memberId == _paidByUserId,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _paidByUserId = memberId;
                  });
                }
              },
            );
          }).toList(),
        ),
      ],
    );
  }
  
  Widget _buildSplitMethodSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Split Method',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Equal'),
              selected: _splitMethod == 'equal',
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _splitMethod = 'equal';
                  });
                }
              },
            ),
            ChoiceChip(
              label: const Text('Unequal'),
              selected: _splitMethod == 'unequal',
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _splitMethod = 'unequal';
                  });
                }
              },
            ),
            ChoiceChip(
              label: const Text('Percentage'),
              selected: _splitMethod == 'percentage',
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _splitMethod = 'percentage';
                  });
                }
              },
            ),
            ChoiceChip(
              label: const Text('Shares'),
              selected: _splitMethod == 'shares',
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _splitMethod = 'shares';
                  });
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        
        // Show the appropriate split method UI
        if (_splitMethod == 'equal')
          _buildEqualSplitUI()
        else if (_splitMethod == 'unequal')
          _buildUnequalSplitUI()
        else if (_splitMethod == 'percentage')
          _buildPercentageSplitUI()
        else if (_splitMethod == 'shares')
          _buildSharesSplitUI(),
      ],
    );
  }
  
  Widget _buildEqualSplitUI() {
    final group = _groupController.groups.firstWhere(
      (g) => g.id == _selectedGroupId,
      orElse: () => Group(
        id: '',
        name: '',
        memberIds: [],
        createdByUserId: '',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
    
    final amount = double.tryParse(_amountController.text) ?? 0;
    final perPersonAmount = amount / group.memberIds.length;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Everyone pays the same amount',
          style: TextStyle(
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(height: 8),
        ...group.memberIds.map((memberId) {
          final isCurrentUser = memberId == _authController.currentUser.value?.id;
          final name = isCurrentUser 
              ? 'You'
              : 'User $memberId'; // In a real app, fetch user names
          
          return ListTile(
            title: Text(name),
            trailing: Text(
              '₹${perPersonAmount.toStringAsFixed(2)}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }).toList(),
      ],
    );
  }
  
  Widget _buildUnequalSplitUI() {
    final group = _groupController.groups.firstWhere(
      (g) => g.id == _selectedGroupId,
      orElse: () => Group(
        id: '',
        name: '',
        memberIds: [],
        createdByUserId: '',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Enter exact amount for each person',
          style: TextStyle(
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(height: 8),
        ...group.memberIds.map((memberId) {
          final isCurrentUser = memberId == _authController.currentUser.value?.id;
          final name = isCurrentUser 
              ? 'You'
              : 'User $memberId'; // In a real app, fetch user names
          
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(name),
                ),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    keyboardType: TextInputType.number,
                    initialValue: (_customSplitAmounts[memberId] ?? 0).toString(),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.currency_rupee, size: 16),
                      contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    ),
                    onChanged: (value) {
                      final amount = double.tryParse(value) ?? 0;
                      setState(() {
                        _customSplitAmounts[memberId] = amount;
                      });
                    },
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ],
    );
  }
  
  Widget _buildPercentageSplitUI() {
    final group = _groupController.groups.firstWhere(
      (g) => g.id == _selectedGroupId,
      orElse: () => Group(
        id: '',
        name: '',
        memberIds: [],
        createdByUserId: '',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Enter percentage for each person (should sum to 100%)',
          style: TextStyle(
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(height: 8),
        ...group.memberIds.map((memberId) {
          final isCurrentUser = memberId == _authController.currentUser.value?.id;
          final name = isCurrentUser 
              ? 'You'
              : 'User $memberId'; // In a real app, fetch user names
          
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(name),
                ),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    keyboardType: TextInputType.number,
                    initialValue: (_customSplitPercentages[memberId] ?? 0).toString(),
                    decoration: const InputDecoration(
                      suffixIcon: Icon(Icons.percent, size: 16),
                      contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    ),
                    onChanged: (value) {
                      final percentage = double.tryParse(value) ?? 0;
                      setState(() {
                        _customSplitPercentages[memberId] = percentage;
                      });
                    },
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ],
    );
  }
  
  Widget _buildSharesSplitUI() {
    final group = _groupController.groups.firstWhere(
      (g) => g.id == _selectedGroupId,
      orElse: () => Group(
        id: '',
        name: '',
        memberIds: [],
        createdByUserId: '',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Assign shares to each person',
          style: TextStyle(
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(height: 8),
        ...group.memberIds.map((memberId) {
          final isCurrentUser = memberId == _authController.currentUser.value?.id;
          final name = isCurrentUser 
              ? 'You'
              : 'User $memberId'; // In a real app, fetch user names
          
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(name),
                ),
                Expanded(
                  flex: 2,
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () {
                          final currentShares = _customSplitShares[memberId] ?? 1;
                          if (currentShares > 0) {
                            setState(() {
                              _customSplitShares[memberId] = currentShares - 1;
                            });
                          }
                        },
                      ),
                      Text('${_customSplitShares[memberId] ?? 1}'),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () {
                          final currentShares = _customSplitShares[memberId] ?? 1;
                          setState(() {
                            _customSplitShares[memberId] = currentShares + 1;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ],
    );
  }
} 