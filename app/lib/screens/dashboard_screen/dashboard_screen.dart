import 'package:app/configs/config.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;
  String _userName = '';
  bool _isLoadingUserData = true;

  // Onboarding data
  Map<String, dynamic> _onboardingData = {};
  int _monthlyIncome = 0;
  int _monthlySavings = 0;
  int _debtAmount = 0;
  List<String> _spendingCategories = [];
  String _financialGoal = '';
  int _numberOfDependents = 0;
  bool _hasEmergencyFund = false;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Fetch user profile
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        // Fetch onboarding data
        DocumentSnapshot onboardingDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('onboarding')
            .doc('profile')
            .get();

        if (mounted) {
          setState(() {
            _userName = userDoc.get('fullName') ?? 'User';

            if (onboardingDoc.exists) {
              _onboardingData = onboardingDoc.data() as Map<String, dynamic>;
              _monthlyIncome = _onboardingData['monthlyIncome'] ?? 0;
              _monthlySavings = _onboardingData['monthlySavings'] ?? 0;
              _debtAmount = _onboardingData['debtAmount'] ?? 0;
              _spendingCategories = List<String>.from(
                _onboardingData['spendingCategories'] ?? [],
              );
              _financialGoal = _onboardingData['financialGoal'] ?? '';
              _numberOfDependents = _onboardingData['numberOfDependents'] ?? 0;
              _hasEmergencyFund = _onboardingData['hasEmergencyFund'] ?? false;
            }

            _isLoadingUserData = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _userName = 'User';
          _isLoadingUserData = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/login');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error logging out: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(child: _buildHomeScreen()),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildNavItem(Icons.home_outlined, Icons.home, 'Home', 0),
                _buildNavItem(Icons.wallet_outlined, Icons.wallet, 'Budget', 1),
                _buildNavItem(
                  Icons.sports_esports_outlined,
                  Icons.sports_esports,
                  'Game',
                  2,
                ),
                _buildNavItem(Icons.chat_outlined, Icons.chat, 'AI Chat', 3),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    IconData outlinedIcon,
    IconData filledIcon,
    String label,
    int index,
  ) {
    bool isSelected = _currentIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          if (index == 0) {
            setState(() {
              _currentIndex = 0;
            });
          } else if (index == 1) {
            Navigator.pushNamed(context, '/budget');
          } else if (index == 2) {
            Navigator.pushNamed(context, '/game');
          } else if (index == 3) {
            Navigator.pushNamed(context, '/ai-chat');
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSelected ? filledIcon : outlinedIcon,
                color: isSelected ? mainColor : Colors.grey[600],
                size: 24,
              ),
              SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected ? mainColor : Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Home Screen
  Widget _buildHomeScreen() {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 160,
          floating: false,
          pinned: true,
          backgroundColor: Colors.white,
          elevation: 0,
          flexibleSpace: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              return FlexibleSpaceBar(
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [mainColor, Color(0xff7CB342)],
                    ),
                  ),
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: MediaQuery.of(context).padding.top + 20,
                    bottom: 20,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              'Welcome Back!',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 4),
                            _isLoadingUserData
                                ? SizedBox(
                                    height: 16,
                                    width: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : Text(
                                    _userName,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                          ],
                        ),
                      ),
                      SizedBox(width: 12),
                      // Logout button
                      Material(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: _logout,
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: EdgeInsets.all(10),
                            child: Icon(
                              Icons.logout,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.all(20),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Financial Overview Card
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: _isLoadingUserData
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(color: mainColor),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Monthly Overview',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[600],
                                ),
                              ),
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                                color: Colors.grey[600],
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Text(
                            '\$${_formatAmount(_monthlyIncome - _debtAmount)}',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          Text(
                            'Available after expenses',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: _buildBalanceItem(
                                  'Income',
                                  '\$${_formatAmount(_monthlyIncome)}',
                                  Icons.arrow_downward,
                                  Colors.green,
                                ),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: _buildBalanceItem(
                                  'Expenses',
                                  '\$${_formatAmount(_debtAmount)}',
                                  Icons.arrow_upward,
                                  Colors.red,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _buildBalanceItem(
                                  'Savings',
                                  '\$${_formatAmount(_monthlySavings)}',
                                  Icons.savings_outlined,
                                  Colors.blue,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
              ),
              SizedBox(height: 24),

              // Financial Insights
              if (!_isLoadingUserData && _onboardingData.isNotEmpty) ...[
                Text(
                  'Your Financial Profile',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 12),
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      if (_financialGoal.isNotEmpty)
                        _buildProfileItem(
                          Icons.flag_outlined,
                          'Financial Goal',
                          _financialGoal,
                          Colors.orange,
                        ),
                      if (_financialGoal.isNotEmpty) Divider(height: 24),
                      _buildProfileItem(
                        Icons.family_restroom_outlined,
                        'Dependents',
                        '$_numberOfDependents ${_numberOfDependents == 1 ? 'person' : 'people'}',
                        Colors.purple,
                      ),
                      Divider(height: 24),
                      _buildProfileItem(
                        Icons.emergency_outlined,
                        'Emergency Fund',
                        _hasEmergencyFund ? 'Yes, I have one' : 'Not yet',
                        _hasEmergencyFund ? Colors.green : Colors.red,
                      ),
                      if (_spendingCategories.isNotEmpty) ...[
                        Divider(height: 24),
                        _buildProfileItem(
                          Icons.shopping_cart_outlined,
                          'Top Spending',
                          _spendingCategories.take(3).join(', '),
                          Colors.blue,
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: 24),
              ],

              // Quick Actions
              Text(
                'Quick Actions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildQuickAction(
                      'Track Budget',
                      Icons.wallet_outlined,
                      Color(0xFF4CAF50),
                      () {
                        Navigator.pushNamed(context, '/budget');
                      },
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildQuickAction(
                      'Play Game',
                      Icons.sports_esports_outlined,
                      Color(0xFF2196F3),
                      () {
                        Navigator.pushNamed(context, '/game');
                      },
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildQuickAction(
                      'Ask AI',
                      Icons.chat_outlined,
                      Color(0xFFFF9800),
                      () {
                        Navigator.pushNamed(context, '/ai-chat');
                      },
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24),

              // Financial Tips based on user data
              if (!_isLoadingUserData && _onboardingData.isNotEmpty) ...[
                Text(
                  'Personalized Tips',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 12),
                if (!_hasEmergencyFund)
                  _buildTipCard(
                    Icons.warning_amber_outlined,
                    'Build Emergency Fund',
                    'Consider setting aside 3-6 months of expenses for emergencies.',
                    Colors.orange,
                  ),
                if (_monthlySavings < (_monthlyIncome * 0.2))
                  _buildTipCard(
                    Icons.savings_outlined,
                    'Increase Your Savings',
                    'Try to save at least 20% of your monthly income for a better financial future.',
                    Colors.blue,
                  ),
                if (_debtAmount > 0)
                  _buildTipCard(
                    Icons.trending_down_outlined,
                    'Manage Your Debt',
                    'Focus on paying down high-interest debt first to save money.',
                    Colors.red,
                  ),
                SizedBox(height: 24),
              ],
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceItem(
    String label,
    String amount,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                Text(
                  amount,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileItem(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 20, color: color),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTipCard(
    IconData icon,
    String title,
    String description,
    Color color,
  ) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatAmount(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }
}
