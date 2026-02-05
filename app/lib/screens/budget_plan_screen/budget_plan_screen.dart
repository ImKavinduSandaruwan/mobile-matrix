import 'dart:convert';
import 'package:app/configs/config.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class BudgetPlanScreen extends StatefulWidget {
  const BudgetPlanScreen({super.key});

  @override
  State<BudgetPlanScreen> createState() => _BudgetPlanScreenState();
}

class BudgetCategory {
  final String name;
  final IconData icon;
  final Color color;
  double budgetAmount;
  double spentAmount;

  BudgetCategory({
    required this.name,
    required this.icon,
    required this.color,
    this.budgetAmount = 0.0,
    this.spentAmount = 0.0,
  });

  double get remainingAmount => budgetAmount - spentAmount;
  double get progressPercentage =>
      budgetAmount > 0 ? (spentAmount / budgetAmount).clamp(0.0, 1.0) : 0.0;
  bool get isOverBudget => spentAmount > budgetAmount;
}

class _BudgetPlanScreenState extends State<BudgetPlanScreen> {
  bool _isLoading = true;
  bool _isSaving = false;
  double _monthlyIncome = 0.0;
  double _totalBudgeted = 0.0;

  List<BudgetCategory> _budgetCategories = [];

  // Default categories that users can add
  final List<Map<String, dynamic>> _defaultCategories = [
    {'name': 'Housing', 'icon': Icons.home, 'color': Colors.blue},
    {'name': 'Food', 'icon': Icons.restaurant, 'color': Colors.orange},
    {
      'name': 'Transportation',
      'icon': Icons.directions_car,
      'color': Colors.green,
    },
    {
      'name': 'Utilities',
      'icon': Icons.electrical_services,
      'color': Colors.yellow[700]!,
    },
    {'name': 'Entertainment', 'icon': Icons.movie, 'color': Colors.purple},
    {'name': 'Healthcare', 'icon': Icons.medical_services, 'color': Colors.red},
    {'name': 'Shopping', 'icon': Icons.shopping_bag, 'color': Colors.pink},
    {'name': 'Education', 'icon': Icons.school, 'color': Colors.indigo},
    {'name': 'Savings', 'icon': Icons.savings, 'color': Colors.teal},
    {'name': 'Travel', 'icon': Icons.flight, 'color': Colors.cyan},
    {'name': 'Insurance', 'icon': Icons.security, 'color': Colors.brown},
    {
      'name': 'Investment',
      'icon': Icons.trending_up,
      'color': Colors.deepPurple,
    },
    {'name': 'Other', 'icon': Icons.more_horiz, 'color': Colors.grey},
  ];

  @override
  void initState() {
    super.initState();
    _loadBudgetData();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadBudgetData() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Load user's monthly income
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('onboarding')
            .doc('profile')
            .get();

        if (userDoc.exists) {
          final data = userDoc.data() as Map<String, dynamic>;
          _monthlyIncome = (data['monthlyIncome'] ?? 0).toDouble();
        }

        // Load saved budget data with real-time listener
        FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('budget')
            .doc('plan')
            .snapshots()
            .listen((DocumentSnapshot budgetDoc) {
              if (budgetDoc.exists && mounted) {
                final budgetData = budgetDoc.data() as Map<String, dynamic>;
                _loadCategoriesFromFirebase(budgetData);
              } else if (mounted) {
                _initializeDefaultCategories();
              }
            });
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading budget data: $e')),
        );
      }
    }
  }

  void _loadCategoriesFromFirebase(Map<String, dynamic> budgetData) {
    List<BudgetCategory> loadedCategories = [];

    final categoriesData =
        budgetData['categories'] as Map<String, dynamic>? ?? {};

    categoriesData.forEach((categoryId, categoryData) {
      final data = categoryData as Map<String, dynamic>;
      loadedCategories.add(
        BudgetCategory(
          name: data['name'] ?? categoryId,
          icon: _getIconFromString(data['iconName'] ?? 'more_horiz'),
          color: Color(data['colorValue'] ?? Colors.grey.value),
          budgetAmount: (data['budget'] ?? 0).toDouble(),
          spentAmount: (data['spent'] ?? 0).toDouble(),
        ),
      );
    });

    setState(() {
      _budgetCategories = loadedCategories;
      _calculateTotalBudgeted();
      _isLoading = false;
    });
  }

  void _initializeDefaultCategories() {
    setState(() {
      _budgetCategories = _defaultCategories
          .take(5)
          .map(
            (category) => BudgetCategory(
              name: category['name'],
              icon: category['icon'],
              color: category['color'],
            ),
          )
          .toList();
      _isLoading = false;
    });
    _saveBudget(); // Save initial categories
  }

  IconData _getIconFromString(String iconName) {
    switch (iconName) {
      case 'home':
        return Icons.home;
      case 'restaurant':
        return Icons.restaurant;
      case 'directions_car':
        return Icons.directions_car;
      case 'electrical_services':
        return Icons.electrical_services;
      case 'movie':
        return Icons.movie;
      case 'medical_services':
        return Icons.medical_services;
      case 'shopping_bag':
        return Icons.shopping_bag;
      case 'school':
        return Icons.school;
      case 'savings':
        return Icons.savings;
      case 'flight':
        return Icons.flight;
      case 'security':
        return Icons.security;
      case 'trending_up':
        return Icons.trending_up;
      default:
        return Icons.more_horiz;
    }
  }

  String _getIconName(IconData icon) {
    if (icon == Icons.home) return 'home';
    if (icon == Icons.restaurant) return 'restaurant';
    if (icon == Icons.directions_car) return 'directions_car';
    if (icon == Icons.electrical_services) return 'electrical_services';
    if (icon == Icons.movie) return 'movie';
    if (icon == Icons.medical_services) return 'medical_services';
    if (icon == Icons.shopping_bag) return 'shopping_bag';
    if (icon == Icons.school) return 'school';
    if (icon == Icons.savings) return 'savings';
    if (icon == Icons.flight) return 'flight';
    if (icon == Icons.security) return 'security';
    if (icon == Icons.trending_up) return 'trending_up';
    return 'more_horiz';
  }

  void _calculateTotalBudgeted() {
    _totalBudgeted = _budgetCategories.fold(
      0.0,
      (sum, category) => sum + category.budgetAmount,
    );
  }

  Future<void> _saveBudget() async {
    setState(() => _isSaving = true);

    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        Map<String, dynamic> budgetData = {
          'categories': {},
          'monthlyIncome': _monthlyIncome,
          'totalBudgeted': _totalBudgeted,
          'lastUpdated': Timestamp.now(),
        };

        for (int i = 0; i < _budgetCategories.length; i++) {
          final category = _budgetCategories[i];
          final categoryId = 'category_$i';
          budgetData['categories'][categoryId] = {
            'name': category.name,
            'iconName': _getIconName(category.icon),
            'colorValue': category.color.value,
            'budget': category.budgetAmount,
            'spent': category.spentAmount,
            'order': i,
          };
        }

        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('budget')
            .doc('plan')
            .set(budgetData, SetOptions(merge: true));

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Budget saved successfully!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving budget: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  void _editCategoryBudget(BudgetCategory category) {
    final TextEditingController controller = TextEditingController(
      text: category.budgetAmount.toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(category.icon, color: category.color),
            SizedBox(width: 8),
            Text('Edit ${category.name} Budget'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Budget Amount',
                prefixText: '\$ ',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Current spent: \$${category.spentAmount.toStringAsFixed(2)}',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                category.budgetAmount = double.tryParse(controller.text) ?? 0.0;
                _calculateTotalBudgeted();
              });
              Navigator.pop(context);
            },
            child: Text('Save'),
          ),
        ],
      ),
    );
  }

  void _addExpense(BudgetCategory category) {
    final TextEditingController amountController = TextEditingController();
    final TextEditingController descriptionController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(category.icon, color: category.color),
            SizedBox(width: 8),
            Text('Add ${category.name} Expense'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixText: '\$ ',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            SizedBox(height: 16),
            TextField(
              controller: descriptionController,
              decoration: InputDecoration(
                labelText: 'Description (optional)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final amount = double.tryParse(amountController.text) ?? 0.0;
              if (amount > 0) {
                setState(() {
                  category.spentAmount += amount;
                });
                Navigator.pop(context);
              }
            },
            child: Text('Add'),
          ),
        ],
      ),
    );
  }

  void _addNewCategory() {
    showDialog(
      context: context,
      builder: (context) => _AddCategoryDialog(
        defaultCategories: _defaultCategories,
        existingCategories: _budgetCategories,
        onCategoryAdded: (name, icon, color) {
          setState(() {
            _budgetCategories.add(
              BudgetCategory(name: name, icon: icon, color: color),
            );
          });
          _saveBudget();
        },
      ),
    );
  }

  void _deleteCategory(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Category'),
        content: Text(
          'Are you sure you want to delete "${_budgetCategories[index].name}"? All associated data will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _budgetCategories.removeAt(index);
                _calculateTotalBudgeted();
              });
              Navigator.pop(context);
              _saveBudget();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _updateMonthlyIncome() {
    final TextEditingController incomeController = TextEditingController(
      text: _monthlyIncome.toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Update Monthly Income'),
        content: TextField(
          controller: incomeController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Monthly Income',
            prefixText: '\$ ',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _monthlyIncome = double.tryParse(incomeController.text) ?? 0.0;
              });
              Navigator.pop(context);
              _saveBudget();
            },
            child: Text('Update'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: mainColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Budget Planner',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.add, color: Colors.white),
            onPressed: _addNewCategory,
          ),
          IconButton(
            icon: Icon(Icons.save, color: Colors.white),
            onPressed: _isSaving ? null : _saveBudget,
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: mainColor))
          : SingleChildScrollView(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildBudgetOverview(),
                  SizedBox(height: 24),
                  _buildBudgetCategories(),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showQuickAddDialog,
        backgroundColor: mainColor,
        icon: Icon(Icons.add),
        label: Text('Quick Add'),
      ),
    );
  }

  Widget _buildBudgetOverview() {
    final remainingIncome = _monthlyIncome - _totalBudgeted;
    final budgetPercentage = _monthlyIncome > 0
        ? (_totalBudgeted / _monthlyIncome)
        : 0.0;

    return GestureDetector(
      onTap: _updateMonthlyIncome,
      child: Container(
        padding: EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [mainColor, Color(0xff7CB342)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: mainColor.withOpacity(0.3),
              blurRadius: 20,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly Income',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '\$${_monthlyIncome.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Budgeted',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '\$${_totalBudgeted.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 20),
            Container(
              height: 8,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.3),
                borderRadius: BorderRadius.circular(4),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: budgetPercentage.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Remaining: \$${remainingIncome.toStringAsFixed(2)}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${(budgetPercentage * 100).toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBudgetCategories() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Budget Categories',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 16),
        ...List.generate(
          _budgetCategories.length,
          (index) => _buildCategoryCard(_budgetCategories[index]),
        ),
      ],
    );
  }

  Widget _buildCategoryCard(BudgetCategory category) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: category.isOverBudget
            ? Border.all(color: Colors.red.withOpacity(0.3), width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: category.color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(category.icon, color: category.color, size: 24),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '\$${category.spentAmount.toStringAsFixed(2)} of \$${category.budgetAmount.toStringAsFixed(2)}',
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    category.isOverBudget
                        ? 'Over by \$${(-category.remainingAmount).toStringAsFixed(2)}'
                        : '\$${category.remainingAmount.toStringAsFixed(2)} left',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: category.isOverBudget ? Colors.red : Colors.green,
                    ),
                  ),
                  SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => _editCategoryBudget(category),
                        icon: Icon(Icons.edit, size: 18),
                        padding: EdgeInsets.all(8),
                        constraints: BoxConstraints(),
                      ),
                      SizedBox(width: 4),
                      IconButton(
                        onPressed: () => _addExpense(category),
                        icon: Icon(Icons.add, size: 18),
                        padding: EdgeInsets.all(8),
                        constraints: BoxConstraints(),
                      ),
                      SizedBox(width: 4),
                      IconButton(
                        onPressed: () => _deleteCategory(
                          _budgetCategories.indexOf(category),
                        ),
                        icon: Icon(Icons.delete, size: 18, color: Colors.red),
                        padding: EdgeInsets.all(8),
                        constraints: BoxConstraints(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 16),
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(4),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: category.progressPercentage,
              child: Container(
                decoration: BoxDecoration(
                  color: category.isOverBudget ? Colors.red : category.color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showQuickAddDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quick Add Expense',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 20),
              Container(
                height: 200,
                child: GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 1.2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: _budgetCategories.length,
                  itemBuilder: (context, index) {
                    final category = _budgetCategories[index];
                    return GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        _addExpense(category);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: category.color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: category.color.withOpacity(0.3),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              category.icon,
                              color: category.color,
                              size: 24,
                            ),
                            SizedBox(height: 8),
                            Text(
                              category.name,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddCategoryDialog extends StatefulWidget {
  final List<Map<String, dynamic>> defaultCategories;
  final List<BudgetCategory> existingCategories;
  final Function(String, IconData, Color) onCategoryAdded;

  const _AddCategoryDialog({
    required this.defaultCategories,
    required this.existingCategories,
    required this.onCategoryAdded,
  });

  @override
  State<_AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<_AddCategoryDialog> {
  final TextEditingController _nameController = TextEditingController();
  IconData _selectedIcon = Icons.category;
  Color _selectedColor = Colors.blue;
  bool _isCustom = false;

  @override
  Widget build(BuildContext context) {
    final availableCategories = widget.defaultCategories.where((category) {
      return !widget.existingCategories.any(
        (existing) => existing.name == category['name'],
      );
    }).toList();

    return AlertDialog(
      title: Text('Add Budget Category'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (availableCategories.isNotEmpty) ...[
              Text('Quick Add:', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 12),
              Container(
                height: 100,
                child: GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    childAspectRatio: 1.0,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: availableCategories.length,
                  itemBuilder: (context, index) {
                    final category = availableCategories[index];
                    return GestureDetector(
                      onTap: () {
                        widget.onCategoryAdded(
                          category['name'],
                          category['icon'],
                          category['color'],
                        );
                        Navigator.pop(context);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: category['color'].withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: category['color'].withOpacity(0.3),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              category['icon'],
                              color: category['color'],
                              size: 20,
                            ),
                            SizedBox(height: 4),
                            Text(
                              category['name'],
                              style: TextStyle(fontSize: 10),
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 16),
              Divider(),
              SizedBox(height: 16),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Custom Category:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Switch(
                  value: _isCustom,
                  onChanged: (value) => setState(() => _isCustom = value),
                ),
              ],
            ),
            if (_isCustom) ...[
              SizedBox(height: 12),
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Category Name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              SizedBox(height: 16),
              Text('Icon:', style: TextStyle(fontWeight: FontWeight.w600)),
              SizedBox(height: 8),
              Container(
                height: 60,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children:
                      [
                            Icons.category,
                            Icons.home,
                            Icons.restaurant,
                            Icons.directions_car,
                            Icons.movie,
                            Icons.shopping_bag,
                            Icons.medical_services,
                            Icons.school,
                          ]
                          .map(
                            (icon) => GestureDetector(
                              onTap: () => setState(() => _selectedIcon = icon),
                              child: Container(
                                margin: EdgeInsets.only(right: 8),
                                padding: EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _selectedIcon == icon
                                      ? _selectedColor.withOpacity(0.2)
                                      : Colors.grey[100],
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _selectedIcon == icon
                                        ? _selectedColor
                                        : Colors.grey[300]!,
                                  ),
                                ),
                                child: Icon(
                                  icon,
                                  color: _selectedIcon == icon
                                      ? _selectedColor
                                      : Colors.grey[600],
                                ),
                              ),
                            ),
                          )
                          .toList(),
                ),
              ),
              SizedBox(height: 16),
              Text('Color:', style: TextStyle(fontWeight: FontWeight.w600)),
              SizedBox(height: 8),
              Container(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children:
                      [
                            Colors.blue,
                            Colors.green,
                            Colors.orange,
                            Colors.red,
                            Colors.purple,
                            Colors.teal,
                            Colors.indigo,
                            Colors.pink,
                          ]
                          .map(
                            (color) => GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedColor = color),
                              child: Container(
                                margin: EdgeInsets.only(right: 8),
                                width: 40,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _selectedColor == color
                                        ? Colors.black
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
        if (_isCustom)
          ElevatedButton(
            onPressed: () {
              if (_nameController.text.trim().isNotEmpty) {
                widget.onCategoryAdded(
                  _nameController.text.trim(),
                  _selectedIcon,
                  _selectedColor,
                );
                Navigator.pop(context);
              }
            },
            child: Text('Add'),
          ),
      ],
    );
  }
}
