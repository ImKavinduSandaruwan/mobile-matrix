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
            _incomeController.text = (data['monthlyIncome'] ?? 0).toString();
            _expensesController.text = (data['debtAmount'] ?? 0).toString();
            _savingsController.text = (data['monthlySavings'] ?? 0).toString();
            _debtController.text = (data['debtAmount'] ?? 0).toString();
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
      final response = await http.post(
        Uri.parse('http://10.143.198.223:8000/chat/analyze'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'financial_state': {
            'income': double.tryParse(_incomeController.text) ?? 0,
            'expenses': double.tryParse(_expensesController.text) ?? 0,
            'savings': double.tryParse(_savingsController.text) ?? 0,
            'debt': double.tryParse(_debtController.text) ?? 0,
            'risk_tolerance': _riskTolerance,
          },
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Remove loading message
        setState(() {
          _messages.removeWhere((msg) => msg.isLoading);
          _sessionId = data['session_id'];
        });

        // Add AI response
        _messages.add(
          ChatMessage(
            text: data['analysis'] ?? 'Analysis completed!',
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
      final response = await http.post(
        Uri.parse('http://10.143.198.223:8000/chat/ask'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'session_id': _sessionId, 'question': userMessage}),
      );

      setState(() {
        _messages.removeWhere((msg) => msg.isLoading);
      });

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final aiResponse = data['answer'] ?? 'No response from AI';

        setState(() {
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

  Widget _buildChatView() {
    return Column(
      children: [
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
    Color color,
  ) {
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
              prefixText: 'Rs. ',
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
