import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen>
    with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  bool _isAnalyzing = false;
  bool _showDataVerification = true;
  String? _sessionId;
  Map<String, dynamic> _onboardingData = {};
  String? _currentRecommendation;
  double? _fhsScore;
  String? _fhsCategory;
  String? _recommendationTitle;
  String? _recommendationDescription;
  String? _projectedGain;
  double? _savingsRatePct;
  double? _debtToIncomePct;
  double? _emergencyFundMonths;

  // Chat messages
  final List<ChatMessage> _messages = [];
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _messageController = TextEditingController();
  late AnimationController _typingAnimationController;

  // Financial data
  final TextEditingController _incomeController = TextEditingController();
  final TextEditingController _expensesController = TextEditingController();
  final TextEditingController _savingsController = TextEditingController();
  final TextEditingController _debtController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  double _riskTolerance = 0.5;

  @override
  void initState() {
    super.initState();
    _typingAnimationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1500),
    )..repeat();
    _loadFinancialData();
  }

  @override
  void dispose() {
    _incomeController.dispose();
    _expensesController.dispose();
    _savingsController.dispose();
    _debtController.dispose();
    _ageController.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    _typingAnimationController.dispose();
    super.dispose();
  }

  Future<void> _loadFinancialData() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        DocumentSnapshot onboardingDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('onboarding')
            .doc('profile')
            .get();

        if (onboardingDoc.exists && mounted) {
          final data = onboardingDoc.data() as Map<String, dynamic>;
          setState(() {
            _onboardingData = data;
            _incomeController.text = (data['monthlyIncome'] ?? 0).toString();
            _savingsController.text = (data['monthlySavings'] ?? 0).toString();
            _debtController.text = (data['debtAmount'] ?? 0).toString();
            if (data['age'] != null) {
              _ageController.text = data['age'].toString();
            }
            _isLoading = false;
          });
        } else {
          setState(() => _isLoading = false);
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading data: $e')));
      }
    }
  }

  Future<void> _getAnalysis() async {
    setState(() {
      _isAnalyzing = true;
      _showDataVerification = false;
    });

    // Add loading message
    _messages.add(
      ChatMessage(
        text: "AI is generating magic for you, please wait... ✨",
        isUser: false,
        isLoading: true,
        timestamp: DateTime.now(),
      ),
    );
    _scrollToBottom();

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not logged in');
      }

      final monthlyIncome = double.tryParse(_incomeController.text) ?? 0;
      final monthlyExpenses = double.tryParse(_expensesController.text) ?? 0;
      final totalSavings = double.tryParse(_savingsController.text) ?? 0;
      final totalDebt = double.tryParse(_debtController.text) ?? 0;
      final age = int.tryParse(_ageController.text) ?? 0;

      final ob = _onboardingData;
      final payload = {
        'user_id': user.uid,
        'onboarding': {
          'monthlyIncome': (ob['monthlyIncome'] as num?)?.toDouble() ?? monthlyIncome,
          'monthlySavings': (ob['monthlySavings'] as num?)?.toDouble() ?? 0,
          'spendingCategories': ob['spendingCategories'] ?? [],
          'debtAmount': (ob['debtAmount'] as num?)?.toDouble() ?? totalDebt,
          'financialGoal': ob['financialGoal'] ?? '',
          'numberOfDependents': ob['numberOfDependents'] ?? 0,
          'hasEmergencyFund': ob['hasEmergencyFund'] ?? false,
          'age': age,
        },
        'verification': {
          'monthly_income': monthlyIncome,
          'monthly_expenses': monthlyExpenses,
          'total_savings': totalSavings,
          'total_debt': totalDebt,
          'risk_tolerance': _riskTolerance,
        },
      };

      final encodedPayload = jsonEncode(payload);
      debugPrint('[chat/start] POST payload: $encodedPayload');

      final response = await http.post(
        Uri.parse('http://192.168.8.134:8000/api/v1/mobile/chat/start'),
        headers: {'Content-Type': 'application/json'},
        body: encodedPayload,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final analysis = data['analysis'] as Map<String, dynamic>?;
        final fh = analysis?['financial_health'] as Map<String, dynamic>?;
        final rec = analysis?['recommendation'] as Map<String, dynamic>?;
        final l2 = analysis?['xai_explanation']?['layer2_counterfactual']
            as Map<String, dynamic>?;
        final metrics =
            analysis?['derived_metrics'] as Map<String, dynamic>?;

        // Remove loading message
        setState(() {
          _messages.removeWhere((msg) => msg.isLoading);
          _sessionId = data['user_id'];
          _fhsScore = (fh?['score'] as num?)?.toDouble();
          _fhsCategory = fh?['category'] as String?;
          _currentRecommendation = rec?['action_code'] as String?;
          _recommendationTitle = rec?['title'] as String?;
          _recommendationDescription = rec?['description'] as String?;
          _projectedGain = l2?['projected_fhs_gain'] as String?;
          _savingsRatePct =
              (metrics?['savings_rate_pct'] as num?)?.toDouble();
          _debtToIncomePct =
              (metrics?['debt_to_income_pct'] as num?)?.toDouble();
          _emergencyFundMonths =
              (metrics?['emergency_fund_months'] as num?)?.toDouble();
        });

        // Add AI response
        _messages.add(
          ChatMessage(
            text: data['initial_message'] ?? 'Analysis completed!',
            isUser: false,
            isLoading: false,
            timestamp: DateTime.now(),
          ),
        );

        setState(() {
          _isAnalyzing = false;
        });
        _scrollToBottom();
      } else {
        throw Exception('Failed to get analysis: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _messages.removeWhere((msg) => msg.isLoading);
        _isAnalyzing = false;
      });

      _messages.add(
        ChatMessage(
          text: "Sorry, I couldn't complete the analysis. Please try again.",
          isUser: false,
          isLoading: false,
          timestamp: DateTime.now(),
        ),
      );
      _scrollToBottom();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _scrollToBottom() {
    Future.delayed(Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage(String text) async {
    if (text.trim().isEmpty || _sessionId == null) return;

    final userMessage = text.trim();
    _messageController.clear();

    setState(() {
      _messages.add(
        ChatMessage(
          text: userMessage,
          isUser: true,
          isLoading: false,
          timestamp: DateTime.now(),
        ),
      );
      _messages.add(
        ChatMessage(
          text: 'AI is generating magic for you, please wait... ✨',
          isUser: false,
          isLoading: true,
          timestamp: DateTime.now(),
        ),
      );
    });

    _scrollToBottom();

    try {
      final encodedPayload = json.encode({
        'user_id': _sessionId,
        'message': userMessage,
      });
      debugPrint('[chat/message] POST payload: $encodedPayload');

      final response = await http.post(
        Uri.parse('http://192.168.8.134:8000/api/v1/mobile/chat/message'),
        headers: {'Content-Type': 'application/json'},
        body: encodedPayload,
      );

      setState(() {
        _messages.removeWhere((msg) => msg.isLoading);
      });

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final aiResponse = data['response'] ?? 'No response from AI';
        final score = (data['fhs_score'] as num?)?.toDouble();
        final recCode = data['current_recommendation'] as String?;

        setState(() {
          if (score != null) _fhsScore = score;
          if (recCode != null && recCode != _currentRecommendation) {
            _currentRecommendation = recCode;
            _recommendationTitle = _formatRecommendation(recCode);
            _recommendationDescription = null;
          }
          _messages.add(
            ChatMessage(
              text: aiResponse,
              isUser: false,
              isLoading: false,
              timestamp: DateTime.now(),
            ),
          );
        });

        _scrollToBottom();
      } else {
        setState(() {
          _messages.add(
            ChatMessage(
              text: 'Sorry, I encountered an error. Please try again.',
              isUser: false,
              isLoading: false,
              timestamp: DateTime.now(),
            ),
          );
        });
      }
    } catch (e) {
      setState(() {
        _messages.removeWhere((msg) => msg.isLoading);
        _messages.add(
          ChatMessage(
            text: 'Network error. Please check your connection and try again.',
            isUser: false,
            isLoading: false,
            timestamp: DateTime.now(),
          ),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Color(0xFFFF9800),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.smart_toy, color: Color(0xFFFF9800), size: 24),
            ),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Financial Advisor',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Personalized Analysis',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (!_showDataVerification && _sessionId != null)
            IconButton(
              icon: Icon(Icons.refresh, color: Colors.white),
              onPressed: () {
                setState(() {
                  _showDataVerification = true;
                  _messages.clear();
                  _sessionId = null;
                  _fhsScore = null;
                  _currentRecommendation = null;
                  _fhsCategory = null;
                  _recommendationTitle = null;
                  _recommendationDescription = null;
                  _projectedGain = null;
                  _savingsRatePct = null;
                  _debtToIncomePct = null;
                  _emergencyFundMonths = null;
                });
              },
            ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: Color(0xFFFF9800)))
          : _showDataVerification
          ? _buildDataVerificationView()
          : _buildChatView(),
    );
  }

  Widget _buildDataVerificationView() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '💰 Verify Your Financial Data',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Review and update your information before analysis',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
          SizedBox(height: 24),

          _buildInputCard(
            'Monthly Income',
            _incomeController,
            Icons.account_balance_wallet,
            Colors.green,
          ),
          SizedBox(height: 16),
          _buildInputCard(
            'Monthly Expenses',
            _expensesController,
            Icons.shopping_cart,
            Colors.orange,
          ),
          SizedBox(height: 16),
          _buildInputCard(
            'Total Savings',
            _savingsController,
            Icons.savings,
            Colors.blue,
          ),
          SizedBox(height: 16),
          _buildInputCard(
            'Total Debt',
            _debtController,
            Icons.credit_card,
            Colors.red,
          ),
          SizedBox(height: 16),
          _buildInputCard(
            'Age',
            _ageController,
            Icons.person_outline,
            Colors.teal,
            isCurrency: false,
          ),
          SizedBox(height: 24),

          // Risk Tolerance
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.trending_up, color: Colors.purple, size: 24),
                    SizedBox(width: 12),
                    Text(
                      'Risk Tolerance: ${_getRiskLabel(_riskTolerance)}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                Slider(
                  value: _riskTolerance,
                  min: 0.0,
                  max: 1.0,
                  divisions: 10,
                  activeColor: Color(0xFFFF9800),
                  onChanged: (value) => setState(() => _riskTolerance = value),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Conservative',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    Text(
                      'Aggressive',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 32),

          // Analyze Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isAnalyzing ? null : _getAnalysis,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFFFF9800),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: _isAnalyzing
                  ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.auto_awesome, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          'Get AI Analysis',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatRecommendation(String code) {
    return code
        .toLowerCase()
        .split('_')
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  Color _scoreColor(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Color(0xFFFF9800);
    if (score >= 40) return Colors.orange;
    return Colors.red;
  }

  Widget _buildMetricChip(String label, String value, IconData icon) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Color(0xFFFF9800)),
          SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 9, color: Colors.grey[600]),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationBanner() {
    final title = _recommendationTitle ??
        (_currentRecommendation != null
            ? _formatRecommendation(_currentRecommendation!)
            : null);

    final metricChips = <Widget>[];
    if (_savingsRatePct != null) {
      metricChips.add(_buildMetricChip(
        'Savings Rate',
        '${_savingsRatePct!.toStringAsFixed(1)}%',
        Icons.savings,
      ));
    }
    if (_emergencyFundMonths != null) {
      metricChips.add(_buildMetricChip(
        'Emergency Fund',
        '${_emergencyFundMonths!.toStringAsFixed(1)} mo',
        Icons.shield,
      ));
    }
    if (_debtToIncomePct != null) {
      metricChips.add(_buildMetricChip(
        'Debt/Income',
        '${_debtToIncomePct!.toStringAsFixed(1)}%',
        Icons.credit_card,
      ));
    }

    return Container(
      margin: EdgeInsets.fromLTRB(12, 10, 12, 0),
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFFF3E0), Color(0xFFFFE0B2)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Color(0xFFFF9800).withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_fhsScore != null) ...[
                Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _scoreColor(_fhsScore!),
                          width: 3,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          _fhsScore!.toStringAsFixed(0),
                          style: TextStyle(
                            color: _scoreColor(_fhsScore!),
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    if (_fhsCategory != null) ...[
                      SizedBox(height: 4),
                      Text(
                        _fhsCategory!.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: _scoreColor(_fhsScore!),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'CURRENT RECOMMENDATION',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    SizedBox(height: 3),
                    if (title != null)
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                    if (_recommendationDescription != null) ...[
                      SizedBox(height: 4),
                      Text(
                        _recommendationDescription!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[800],
                          height: 1.3,
                        ),
                      ),
                    ],
                    if (_projectedGain != null) ...[
                      SizedBox(height: 6),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green[200]!),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.trending_up,
                              size: 12,
                              color: Colors.green[700],
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Projected gain: $_projectedGain',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.green[800],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (metricChips.isNotEmpty) ...[
            SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (int i = 0; i < metricChips.length; i++) ...[
                    metricChips[i],
                    if (i < metricChips.length - 1) SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChatView() {
    return Column(
      children: [
        if (_fhsScore != null || _currentRecommendation != null)
          _buildRecommendationBanner(),
        // Chat messages
        Expanded(
          child: _messages.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline,
                        size: 80,
                        color: Colors.grey[300],
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Verifying your data...',
                        style: TextStyle(color: Colors.grey[600], fontSize: 16),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.all(16),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    return _buildMessageBubble(_messages[index]);
                  },
                ),
        ),

        // Input area (only show after session established)
        if (_sessionId != null && !_isAnalyzing) _buildInputArea(),
      ],
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: message.isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!message.isUser) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Color(0xFFFF9800),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.smart_toy, color: Colors.white, size: 20),
            ),
            SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: message.isUser ? Color(0xFF8BC34A) : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(message.isUser ? 20 : 4),
                  bottomRight: Radius.circular(message.isUser ? 4 : 20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 5,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: message.isLoading
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildDot(0),
                        SizedBox(width: 4),
                        _buildDot(1),
                        SizedBox(width: 4),
                        _buildDot(2),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            message.text,
                            style: TextStyle(
                              color: Colors.black87,
                              fontSize: 15,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Text(
                      message.text,
                      style: TextStyle(
                        color: message.isUser ? Colors.white : Colors.black87,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
            ),
          ),
          if (message.isUser) ...[
            SizedBox(width: 8),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Color(0xFF8BC34A),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.person, color: Colors.white, size: 20),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDot(int index) {
    return AnimatedBuilder(
      animation: _typingAnimationController,
      builder: (context, child) {
        double delay = index * 0.2;
        double value = (_typingAnimationController.value - delay) % 1.0;
        double opacity = (value < 0.5) ? value * 2 : (1.0 - value) * 2;
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: Colors.grey[400]!.withOpacity(opacity),
            shape: BoxShape.circle,
          ),
        );
      },
    );
  }

  Widget _buildInputArea() {
    return Container(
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
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Ask me anything...',
                      hintStyle: TextStyle(color: Colors.grey[500]),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ),
              ),
              SizedBox(width: 8),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFFF9800), Color(0xFFFF6D00)],
                  ),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: Icon(Icons.send_rounded, color: Colors.white, size: 20),
                  onPressed: () => _sendMessage(_messageController.text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputCard(
    String label,
    TextEditingController controller,
    IconData icon,
    Color color, {
    bool isCurrency = true,
  }) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 24),
              SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              prefixText: isCurrency ? 'Rs. ' : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Color(0xFFFF9800), width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getRiskLabel(double value) {
    if (value < 0.3) return 'Conservative';
    if (value < 0.7) return 'Moderate';
    return 'Aggressive';
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final bool isLoading;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.isLoading,
    required this.timestamp,
  });
}
