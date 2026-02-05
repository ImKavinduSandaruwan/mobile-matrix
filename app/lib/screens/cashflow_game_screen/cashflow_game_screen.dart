import 'dart:math';
import 'package:app/configs/config.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

class CashflowGameScreen extends StatefulWidget {
  const CashflowGameScreen({super.key});

  @override
  State<CashflowGameScreen> createState() => _CashflowGameScreenState();
}

class _CashflowGameScreenState extends State<CashflowGameScreen>
    with SingleTickerProviderStateMixin {
  String? selectedProfession;
  String? selectedDream;
  bool gameStarted = false;
  bool showFinancialStatement = false;

  // Game state
  GamePlayer? player;
  int currentPosition = 0;
  bool isRolling = false;
  int lastRoll = 0;
  List<String> gameLog = [];
  bool inFastTrack = false;
  int charityTurnsRemaining = 0;

  late AnimationController _diceAnimationController;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _diceAnimationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _diceAnimationController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  // Play sound effects from assets
  Future<void> _playSound(String soundType) async {
    try {
      String soundAsset;
      switch (soundType) {
        case 'payday':
          soundAsset = 'assets/sounds/payday.mp3';
          break;
        case 'baby':
          soundAsset = 'assets/sounds/baby.mp3';
          break;
        case 'doodad':
        case 'opportunity':
          soundAsset = 'assets/sounds/notification.mp3';
          break;
        case 'charity':
        case 'fasttrack':
          soundAsset = 'assets/sounds/success.mp3';
          break;
        case 'downsized':
          soundAsset = 'assets/sounds/error.mp3';
          break;
        case 'dice':
          soundAsset = 'assets/sounds/dice.mp3';
          break;
        case 'win':
          soundAsset = 'assets/sounds/win.mp3';
          break;
        default:
          return;
      }
      await _audioPlayer.setAsset(soundAsset);
      await _audioPlayer.play();
    } catch (e) {
      // Silent fail - don't disrupt gameplay if sound fails
      print('Sound error: $e');
    }
  }

  void _startGame() {
    if (selectedProfession == null || selectedDream == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select profession and dream first!')),
      );
      return;
    }

    setState(() {
      player = GamePlayer.fromProfession(selectedProfession!);
      player!.dream = selectedDream!;
      gameStarted = true;
      currentPosition = 0;
      gameLog.add('🎮 Game Started! Profession: $selectedProfession');
      gameLog.add(
        '💰 Starting Cash: \$${player!.cash} | Salary: \$${player!.salary}',
      );
      gameLog.add('🎯 Dream: $selectedDream');
    });
  }

  void _rollDice() {
    if (isRolling) return;

    // Check if player is downsized (skip turn)
    if (player!.downsizedTurns > 0) {
      setState(() {
        player!.downsizedTurns--;
        gameLog.insert(
          0,
          '❌ Downsized! Skipping turn (${player!.downsizedTurns} turns remaining)',
        );
      });
      return;
    }

    setState(() {
      isRolling = true;
    });

    _diceAnimationController.forward(from: 0);
    _playSound('dice'); // Dice roll sound

    Future.delayed(Duration(milliseconds: 500), () {
      final random = Random();
      int diceCount = charityTurnsRemaining > 0 ? 2 : 1;
      lastRoll = 0;
      for (int i = 0; i < diceCount; i++) {
        lastRoll += random.nextInt(6) + 1;
      }

      if (charityTurnsRemaining > 0) {
        charityTurnsRemaining--;
      }

      setState(() {
        currentPosition = (currentPosition + lastRoll) % 24;
        isRolling = false;
        _handleSpace(currentPosition);
      });
    });
  }

  void _handleSpace(int position) {
    final spaces = inFastTrack ? _fastTrackSpaces : _ratRaceSpaces;
    final space = spaces[position % spaces.length];

    gameLog.insert(0, '🎲 Rolled $lastRoll - Landed on ${space['name']}');

    switch (space['type']) {
      case 'payday':
        _handlePayday();
        break;
      case 'opportunity':
        _showOpportunityCard(space['size'] ?? 'small');
        break;
      case 'market':
        _showMarketCard();
        break;
      case 'doodad':
        _handleDoodad();
        break;
      case 'charity':
        _handleCharity();
        break;
      case 'baby':
        _handleBaby();
        break;
      case 'downsized':
        _handleDownsized();
        break;
      case 'dream':
        _handleDream();
        break;
    }

    _checkFastTrackEligibility();
  }

  void _offerEmergencyLoan() {
    final deficit = -player!.cash;
    final loanAmount =
        ((deficit / 1000).ceil() * 1000); // Round up to nearest 1000
    final monthlyPayment = (loanAmount * 0.1).toInt(); // 10% monthly interest

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('⚠️ Emergency Loan Required'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your cash is negative! You need a loan to continue.',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            Text('Current Cash: \$${player!.cash}'),
            Text('Loan Amount: \$${loanAmount}'),
            Text(
              'Monthly Payment: \$${monthlyPayment}',
              style: TextStyle(color: Colors.red),
            ),
            SizedBox(height: 8),
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'This will increase your expenses by \$${monthlyPayment}/month!',
                style: TextStyle(fontSize: 11, color: Colors.red[900]),
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              setState(() {
                player!.cash += loanAmount;
                player!.expenses += monthlyPayment;
                player!.liabilities.add(
                  Liability(
                    name: 'Emergency Loan',
                    totalAmount: loanAmount,
                    monthlyPayment: monthlyPayment,
                    type: 'loan',
                  ),
                );
                gameLog.insert(
                  0,
                  '🚨 Emergency Loan: \$${loanAmount} (\$${monthlyPayment}/mo)',
                );
              });
              Navigator.pop(context);
            },
            child: Text('Take Loan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _handlePayday() {
    _playSound('payday'); // Cash register sound

    // Calculate income: salary (half if downsized) + passive income
    final income = player!.calculateTotalIncome();

    setState(() {
      // Add income to cash
      player!.cash += income;
      gameLog.insert(0, '💰 Payday! Received \$${income}');

      // Deduct expenses
      player!.cash -= player!.expenses;
      gameLog.insert(0, '💸 Expenses paid: \$${player!.expenses}');

      // Show net result
      final netCashFlow = income - player!.expenses;
      if (netCashFlow < 0) {
        gameLog.insert(
          0,
          '⚠️ Warning: Expenses exceed income! Net: \$${netCashFlow} (Cash: \$${player!.cash})',
        );
      } else {
        gameLog.insert(
          0,
          '✅ Net cash flow: +\$${netCashFlow} (Cash: \$${player!.cash})',
        );
      }
    });

    // Offer debt repayment option after payday
    if (player!.liabilities.isNotEmpty) {
      Future.delayed(Duration(milliseconds: 300), () {
        _showDebtRepaymentDialog();
      });
    }
  }

  void _showDebtRepaymentDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('💳 Repay Debts?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You have ${player!.liabilities.length} debts. Pay off any?',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            Text('Current Cash: \$${player!.cash}'),
            SizedBox(height: 12),
            Container(
              constraints: BoxConstraints(maxHeight: 200),
              child: SingleChildScrollView(
                child: Column(
                  children: player!.liabilities.map((liability) {
                    final canAfford = player!.cash >= liability.totalAmount;
                    return Card(
                      color: canAfford ? Colors.green[50] : Colors.grey[100],
                      margin: EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        dense: true,
                        title: Text(
                          liability.name,
                          style: TextStyle(fontSize: 13),
                        ),
                        subtitle: Text(
                          'Total: \$${liability.totalAmount} | \$${liability.monthlyPayment}/mo',
                          style: TextStyle(fontSize: 11),
                        ),
                        trailing: canAfford
                            ? IconButton(
                                icon: Icon(
                                  Icons.check_circle,
                                  color: mainColor,
                                ),
                                onPressed: () {
                                  setState(() {
                                    player!.cash -= liability.totalAmount;
                                    player!.expenses -=
                                        liability.monthlyPayment;
                                    player!.liabilities.remove(liability);
                                    gameLog.insert(
                                      0,
                                      '✅ Paid off ${liability.name} (\$${liability.totalAmount})',
                                    );
                                  });
                                  Navigator.pop(context);
                                  // Show again if more debts
                                  if (player!.liabilities.isNotEmpty) {
                                    Future.delayed(
                                      Duration(milliseconds: 200),
                                      () {
                                        _showDebtRepaymentDialog();
                                      },
                                    );
                                  }
                                },
                              )
                            : Icon(Icons.cancel, color: Colors.grey),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            SizedBox(height: 8),
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Icon(Icons.lightbulb, size: 14, color: Colors.blue),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Paying off debts reduces monthly expenses!',
                      style: TextStyle(fontSize: 10, color: Colors.blue[900]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Skip'),
          ),
        ],
      ),
    );
  }

  void _showOpportunityCard(String size) {
    _playSound('opportunity'); // Notification sound
    final opportunities = size == 'big' ? _bigDeals : _smallDeals;
    final deal = opportunities[Random().nextInt(opportunities.length)];

    showDialog(
      context: context,
      builder: (context) => _buildOpportunityDialog(deal),
    );
  }

  void _showMarketCard() {
    final random = Random();

    // 30% chance for stock split if player has stocks
    final hasStocks = player!.assets.any((a) => a.type == 'Stock');
    if (hasStocks && random.nextDouble() < 0.3) {
      final stock = player!.assets.firstWhere((a) => a.type == 'Stock');

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('📈 Stock Split!'),
          content: Text(
            '${stock.company ?? stock.name} announces 2:1 stock split! Your shares doubled!',
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: mainColor),
              onPressed: () {
                setState(() {
                  stock.shares = (stock.shares ?? 1) * 2;
                  stock.currentValue = stock.currentValue ~/ 2;
                  gameLog.insert(
                    0,
                    '📈 Stock Split! ${stock.name} shares doubled to ${stock.shares}',
                  );
                });
                Navigator.pop(context);
              },
              child: Text('OK', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
      return;
    }

    // Otherwise show sell opportunity
    if (player!.assets.isEmpty) {
      gameLog.insert(0, '📈 Market event - No assets to sell');
      return;
    }

    final asset = player!.assets[random.nextInt(player!.assets.length)];
    final sellPrice = (asset.purchasePrice * (1.2 + random.nextDouble() * 0.5))
        .toInt();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('📈 Market Opportunity'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sell ${asset.name}?',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text('Purchase Price: \$${asset.purchasePrice}'),
            Text(
              'Market Price: \$${sellPrice}',
              style: TextStyle(color: mainColor, fontWeight: FontWeight.bold),
            ),
            Text('Gain: \$${sellPrice - asset.purchasePrice}'),
            if (asset.loanAmount != null && asset.loanAmount! > 0) ...[
              SizedBox(height: 8),
              Text(
                'Outstanding Loan: \$${asset.loanAmount}',
                style: TextStyle(color: Colors.red),
              ),
              Text(
                'Net After Payoff: \$${sellPrice - asset.loanAmount!}',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Keep Asset'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: mainColor),
            onPressed: () {
              setState(() {
                var netProceeds = sellPrice;

                // Pay off loan if exists
                if (asset.loanAmount != null && asset.loanAmount! > 0) {
                  netProceeds -= asset.loanAmount!;
                  // Remove loan from liabilities
                  player!.liabilities.removeWhere(
                    (l) => l.name == '${asset.name} Loan',
                  );
                  player!.expenses -= (asset.loanAmount! * 0.01).toInt();
                }

                player!.cash += netProceeds;
                player!.passiveIncome -= asset.cashFlow;
                player!.assets.remove(asset);

                gameLog.insert(
                  0,
                  '💰 Sold ${asset.name} for \$${netProceeds} net',
                );
              });
              Navigator.pop(context);
            },
            child: Text('Sell', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _handleDoodad() {
    _playSound('doodad'); // Purchase/expense sound
    final doodads = [
      {'name': 'Vacation', 'cost': 1000},
      {'name': 'New TV', 'cost': 500},
      {'name': 'Concert Tickets', 'cost': 300},
      {'name': 'Shopping Spree', 'cost': 800},
      {'name': 'Restaurant Bill', 'cost': 200},
      {'name': 'New Phone', 'cost': 600},
      {'name': 'Jewelry', 'cost': 1200},
    ];
    final doodad = doodads[Random().nextInt(doodads.length)];

    setState(() {
      player!.cash -= doodad['cost'] as int;
      gameLog.insert(
        0,
        '🛍️ Doodad! Spent \$${doodad['cost']} on ${doodad['name']} (Cash: \$${player!.cash})',
      );
    });

    // Check if need emergency loan
    if (player!.cash < 0) {
      _offerEmergencyLoan();
    }
  }

  void _handleCharity() {
    _playSound('charity'); // Success chime
    final donation = (player!.calculateTotalIncome() * 0.1).toInt();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('❤️ Charity'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Donate \$${donation} (10% of income) to gain special dice boost!',
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 12),
            Text(
              'Choose your dice boost for next 3 turns:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Skip'),
          ),
          ...[1, 2, 3].map(
            (diceCount) => TextButton(
              onPressed: () {
                if (player!.cash >= donation) {
                  setState(() {
                    player!.cash -= donation;
                    charityTurnsRemaining = 3;
                    // Store dice choice - we'll use this in _rollDice
                    gameLog.insert(
                      0,
                      '❤️ Donated \$${donation} - Roll up to ${diceCount} dice for 3 turns!',
                    );
                  });
                }
                Navigator.pop(context);
              },
              child: Text('${diceCount} Dice'),
            ),
          ),
        ],
      ),
    );
  }

  void _handleBaby() {
    if (player!.babies >= 3) {
      gameLog.insert(0, '👶 Baby space - Max babies reached');
      return;
    }

    _playSound('baby'); // Baby crying sound
    setState(() {
      player!.babies++;
      player!.expenses += 200;
      gameLog.insert(
        0,
        '👶 Baby! Expenses increased by \$200 (Total babies: ${player!.babies})',
      );
    });
  }

  void _handleDownsized() {
    _playSound('downsized'); // Losing/error sound
    final expensePayment = player!.expenses;

    setState(() {
      player!.downsizedTurns = 2;
      player!.cash -= expensePayment;
      gameLog.insert(
        0,
        '💼 Downsized! Skip 2 turns and paid \$${expensePayment} expenses',
      );
    });

    // Check if need emergency loan
    if (player!.cash < 0) {
      _offerEmergencyLoan();
    }
  }

  void _handleDream() {
    final dreamCost = _getDreamCost(player!.dream!);
    if (player!.cash >= dreamCost) {
      _showWinDialog();
    } else {
      gameLog.insert(
        0,
        '🎯 Dream space - Need \$${dreamCost - player!.cash} more!',
      );
    }
  }

  void _checkFastTrackEligibility() {
    if (!inFastTrack && player!.passiveIncome > player!.expenses) {
      _playSound('fasttrack'); // Level up sound
      setState(() {
        inFastTrack = true;
        gameLog.insert(
          0,
          '🎉 ESCAPED THE RAT RACE! Welcome to the Fast Track!',
        );
      });
      _showFastTrackDialog();
    }
  }

  void _showFastTrackDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('🎉 Fast Track!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.celebration, size: 60, color: mainColor),
            SizedBox(height: 16),
            Text(
              'Congratulations! Your passive income (\$${player!.passiveIncome}) exceeds your expenses (\$${player!.expenses})!',
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              'Now pursue your dream: ${player!.dream}',
              style: TextStyle(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: mainColor),
            onPressed: () => Navigator.pop(context),
            child: Text('Continue', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showWinDialog() {
    _playSound('win'); // Victory sound
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('🏆 YOU WIN!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.emoji_events, size: 80, color: Color(0xFFFFD700)),
            SizedBox(height: 16),
            Text(
              'You achieved your dream: ${player!.dream}!',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 12),
            Text('Final Cash: \$${player!.cash}'),
            Text('Passive Income: \$${player!.passiveIncome}'),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: mainColor),
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                gameStarted = false;
                selectedProfession = null;
                selectedDream = null;
              });
            },
            child: Text('New Game', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Color(0xFF2196F3),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Cash Flow Game',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: gameStarted
            ? [
                IconButton(
                  icon: Icon(Icons.help_outline, color: Colors.white),
                  onPressed: _showHelpDialog,
                ),
              ]
            : null,
      ),
      body: gameStarted ? _buildGameScreen() : _buildSetupScreen(),
    );
  }

  Widget _buildSetupScreen() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2196F3), Color(0xFF1976D2)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Icon(Icons.sports_esports, size: 60, color: Colors.white),
                SizedBox(height: 12),
                Text(
                  'CASHFLOW',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Escape the Rat Race',
                  style: TextStyle(fontSize: 16, color: Colors.white70),
                ),
              ],
            ),
          ),
          SizedBox(height: 24),

          // Profession Selection
          _buildSectionTitle('Choose Your Profession'),
          SizedBox(height: 12),
          ...Professions.all.map((prof) => _buildProfessionCard(prof)),
          SizedBox(height: 24),

          // Dream Selection
          _buildSectionTitle('Choose Your Dream'),
          SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: Dreams.all
                .map((dream) => _buildDreamChip(dream))
                .toList(),
          ),
          SizedBox(height: 32),

          // Start Button
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: mainColor,
              padding: EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _startGame,
            child: Text(
              'START GAME',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildProfessionCard(Map<String, dynamic> prof) {
    final isSelected = selectedProfession == prof['name'];
    return Card(
      elevation: isSelected ? 4 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? mainColor : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: () => setState(() => selectedProfession = prof['name']),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: isSelected
                      ? mainColor.withOpacity(0.1)
                      : Colors.grey[200],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  prof['icon'],
                  color: isSelected ? mainColor : Colors.grey[600],
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      prof['name'],
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Salary: \$${prof['salary']} | Expenses: \$${prof['expenses']}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(Icons.check_circle, color: mainColor, size: 28),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDreamChip(String dream) {
    final isSelected = selectedDream == dream;
    return FilterChip(
      label: Text(dream),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => selectedDream = selected ? dream : null);
      },
      backgroundColor: Colors.white,
      selectedColor: mainColor.withOpacity(0.2),
      checkmarkColor: mainColor,
      side: BorderSide(color: isSelected ? mainColor : Colors.grey[300]!),
    );
  }

  Widget _buildGameScreen() {
    return Column(
      children: [
        // Status Bar
        Container(
          color: inFastTrack ? mainColor : Color(0xFF2196F3),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildStatItem(
                      'Cash',
                      '\$${player!.cash}',
                      Icons.attach_money,
                    ),
                    _buildStatItem(
                      'Income',
                      '\$${player!.calculateTotalIncome()}',
                      Icons.trending_up,
                    ),
                    _buildStatItem(
                      'Expenses',
                      '\$${player!.expenses}',
                      Icons.trending_down,
                    ),
                  ],
                ),
                SizedBox(height: 8),
                _buildProgressBar(),
              ],
            ),
          ),
        ),

        // Main Game Area - Mobile friendly single column layout
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                // Game Board with Dice
                Container(
                  color: Colors.grey[100],
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildGameBoard(),
                      SizedBox(height: 16),
                      _buildDiceArea(),
                    ],
                  ),
                ),

                // Action Buttons
                Container(
                  color: Colors.white,
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(child: _buildStatementButton()),
                      SizedBox(width: 12),
                      Expanded(child: _buildAssetsButton()),
                    ],
                  ),
                ),

                // Game Log
                Container(
                  color: Colors.white,
                  height: 200,
                  child: _buildGameLog(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 18),
          SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Text(label, style: TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    final progress = player!.expenses > 0
        ? (player!.passiveIncome / player!.expenses).clamp(0.0, 1.0)
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              inFastTrack ? 'Fast Track Progress' : 'Passive Income Progress',
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
            Text(
              inFastTrack
                  ? 'Dream: ${player!.dream}'
                  : '\$${player!.passiveIncome} / \$${player!.expenses}',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.white30,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildGameBoard() {
    return AspectRatio(
      aspectRatio: 1.0,
      child: Container(
        margin: EdgeInsets.all(8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: inFastTrack
                ? [mainColor.withOpacity(0.1), mainColor.withOpacity(0.05)]
                : [Color(0xFFE3F2FD), Color(0xFFBBDEFB)],
          ),
          border: Border.all(
            color: inFastTrack ? mainColor : Color(0xFF2196F3),
            width: 4,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Decorative circles pattern
            Positioned(
              top: 30,
              left: 30,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.3),
                ),
              ),
            ),
            Positioned(
              bottom: 40,
              right: 40,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.3),
                ),
              ),
            ),

            // Board spaces around the perimeter
            ..._buildBoardSpaces(),

            // Center content
            Center(
              child: Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      inFastTrack ? Icons.rocket_launch : Icons.loop,
                      size: 40,
                      color: inFastTrack ? mainColor : Color(0xFF2196F3),
                    ),
                    SizedBox(height: 8),
                    Text(
                      inFastTrack ? 'FAST\nTRACK' : 'RAT\nRACE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        height: 1.1,
                        color: inFastTrack ? mainColor : Color(0xFF2196F3),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      inFastTrack ? 'Chase your dream!' : 'Escape the cycle',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: Colors.grey[700]),
                    ),
                    SizedBox(height: 8),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: inFastTrack
                            ? mainColor.withOpacity(0.1)
                            : Color(0xFF2196F3).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Position: ${currentPosition + 1}/24',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: inFastTrack ? mainColor : Color(0xFF2196F3),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Player token
            _buildPlayerTokenOnBoard(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBoardSpaces() {
    List<Widget> spaces = [];
    final spaces24 = inFastTrack ? _fastTrackSpaces : _ratRaceSpaces;

    // Create 12 visible spaces around the board (simplified view)
    for (int i = 0; i < 12; i++) {
      final spaceData = spaces24[i * 2 % spaces24.length];
      double angle = (i / 12) * 2 * pi;
      double radius = 140;

      // Calculate position
      double x = radius * cos(angle - pi / 2);
      double y = radius * sin(angle - pi / 2);

      spaces.add(
        Positioned(
          left: x + 150,
          top: y + 150,
          child: _buildBoardSpace(spaceData, i * 2),
        ),
      );
    }

    return spaces;
  }

  Widget _buildBoardSpace(Map<String, dynamic> spaceData, int index) {
    final isCurrentSpace = index == currentPosition;
    final Color spaceColor;
    final IconData spaceIcon;

    switch (spaceData['type']) {
      case 'payday':
        spaceColor = Color(0xFF4CAF50);
        spaceIcon = Icons.attach_money;
        break;
      case 'opportunity':
        spaceColor = Color(0xFFFFC107);
        spaceIcon = Icons.lightbulb;
        break;
      case 'market':
        spaceColor = Color(0xFF2196F3);
        spaceIcon = Icons.trending_up;
        break;
      case 'doodad':
        spaceColor = Color(0xFFE91E63);
        spaceIcon = Icons.shopping_bag;
        break;
      case 'charity':
        spaceColor = Color(0xFFFF5722);
        spaceIcon = Icons.favorite;
        break;
      case 'baby':
        spaceColor = Color(0xFF9C27B0);
        spaceIcon = Icons.child_care;
        break;
      case 'downsized':
        spaceColor = Color(0xFF795548);
        spaceIcon = Icons.trending_down;
        break;
      case 'dream':
        spaceColor = Color(0xFFFFD700);
        spaceIcon = Icons.star;
        break;
      default:
        spaceColor = Colors.grey;
        spaceIcon = Icons.help;
    }

    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: isCurrentSpace ? spaceColor : spaceColor.withOpacity(0.7),
        shape: BoxShape.circle,
        border: Border.all(
          color: isCurrentSpace ? Colors.white : spaceColor,
          width: isCurrentSpace ? 3 : 2,
        ),
        boxShadow: isCurrentSpace
            ? [
                BoxShadow(
                  color: spaceColor.withOpacity(0.5),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: Icon(
        spaceIcon,
        color: Colors.white,
        size: isCurrentSpace ? 22 : 18,
      ),
    );
  }

  Widget _buildPlayerTokenOnBoard() {
    // Calculate player position on the circular path
    double angle = (currentPosition / 24) * 2 * pi;
    double radius = 140;
    double x = radius * cos(angle - pi / 2);
    double y = radius * sin(angle - pi / 2);

    return Positioned(
      left: x + 150 - 20,
      top: y + 150 - 20,
      child: _buildPlayerToken(),
    );
  }

  Widget _buildPlayerToken() {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: mainColor,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Icon(Icons.person, color: Colors.white, size: 24),
    );
  }

  Widget _buildDiceArea() {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _diceAnimationController,
            builder: (context, child) {
              return Transform.rotate(
                angle: _diceAnimationController.value * 2 * pi,
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Color(0xFF2196F3), width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      lastRoll > 0 ? lastRoll.toString() : '?',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2196F3),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          SizedBox(width: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: mainColor,
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: isRolling ? null : _rollDice,
                icon: Icon(Icons.casino, color: Colors.white),
                label: Text(
                  charityTurnsRemaining > 0 ? 'Roll 2 Dice' : 'Roll Dice',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (charityTurnsRemaining > 0)
                Padding(
                  padding: EdgeInsets.only(top: 6, left: 4),
                  child: Row(
                    children: [
                      Icon(Icons.favorite, color: Colors.red, size: 14),
                      SizedBox(width: 4),
                      Text(
                        'Bonus: $charityTurnsRemaining turns left',
                        style: TextStyle(fontSize: 11, color: mainColor),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatementButton() {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: Color(0xFF2196F3),
        foregroundColor: Colors.white,
        padding: EdgeInsets.symmetric(vertical: 14),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(Icons.account_balance_wallet, size: 20),
      label: Text(
        'Statement',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
      ),
      onPressed: () {
        setState(() => showFinancialStatement = true);
        _showFinancialStatementDialog();
      },
    );
  }

  Widget _buildAssetsButton() {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: mainColor,
        foregroundColor: Colors.white,
        padding: EdgeInsets.symmetric(vertical: 14),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(Icons.business_center, size: 20),
      label: Text(
        'Assets',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
      ),
      onPressed: _showAssetsDialog,
    );
  }

  Widget _buildGameLog() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(top: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
            ),
            child: Row(
              children: [
                Icon(Icons.history, size: 16, color: Colors.grey[700]),
                SizedBox(width: 8),
                Text(
                  'Game Log',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.all(12),
              itemCount: gameLog.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    gameLog[index],
                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOpportunityDialog(Map<String, dynamic> deal) {
    final isRealEstate =
        deal['type'] == 'Real Estate' || deal['type'] == 'Business';
    final downPaymentPercent = isRealEstate
        ? 0.2
        : 1.0; // 20% down for real estate
    final downPayment = ((deal['cost'] as int) * downPaymentPercent).toInt();
    final loanAmount = isRealEstate ? ((deal['cost'] as int) * 0.8).toInt() : 0;
    final loanPayment = loanAmount > 0
        ? (loanAmount * 0.01).toInt()
        : 0; // 1% monthly
    final netCashFlow = ((deal['cashFlow'] ?? 0) as int) - loanPayment;
    final canAfford = player!.cash >= downPayment;

    final roi = deal['cashFlow'] != null && deal['cashFlow'] > 0
        ? ((deal['cashFlow'] * 12 / deal['cost']) * 100).toStringAsFixed(1)
        : '0';
    final isStock = deal['type'] == 'Stock';

    return AlertDialog(
      title: Row(
        children: [
          Icon(
            isStock ? Icons.show_chart : Icons.lightbulb,
            color: isStock ? Color(0xFF2196F3) : Color(0xFFFFC107),
          ),
          SizedBox(width: 8),
          Expanded(child: Text('${deal['type']} Opportunity')),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              deal['name'],
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (isStock && deal['company'] != null)
              Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Ticker: ${deal['company']}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            SizedBox(height: 12),
            _buildDealRow('Total Price', '\$${deal['cost']}'),
            if (isRealEstate) ...[
              _buildDealRow(
                'Down Payment (20%)',
                '\$${downPayment}',
                color: Colors.orange,
              ),
              _buildDealRow(
                'Loan Amount',
                '\$${loanAmount}',
                color: Colors.red[700],
              ),
              _buildDealRow(
                'Loan Payment/mo',
                '\$${loanPayment}',
                color: Colors.red,
              ),
            ],
            if (!isRealEstate && isStock && deal['shares'] != null)
              _buildDealRow(
                'Shares',
                '${deal['shares']}',
                color: Colors.grey[700],
              ),
            if (deal['cashFlow'] != null)
              _buildDealRow(
                isStock ? 'Dividend/month' : 'Cash Flow/month',
                '\$${deal['cashFlow']}',
                color: deal['cashFlow'] > 0 ? mainColor : Colors.red,
              ),
            if (isRealEstate)
              _buildDealRow(
                'Net Cash Flow',
                '\$${netCashFlow}',
                color: netCashFlow > 0 ? mainColor : Colors.red,
              ),
            if (deal['cashFlow'] != null && deal['cashFlow'] > 0)
              _buildDealRow('Annual ROI', '$roi%', color: Colors.green[700]),
            if (isStock)
              Padding(
                padding: EdgeInsets.only(top: 8),
                child: Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 16, color: Colors.blue),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Stock value changes with market',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.blue[900],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (netCashFlow < 0)
              Padding(
                padding: EdgeInsets.only(top: 8),
                child: Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning, size: 16, color: Colors.red),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Negative cash flow! Will drain money monthly',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.red[900],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: canAfford ? mainColor.withOpacity(0.1) : Colors.red[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    canAfford ? Icons.check_circle : Icons.error,
                    color: canAfford ? mainColor : Colors.red,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      canAfford
                          ? 'You can afford ${isRealEstate ? "the down payment" : "this"}'
                          : 'Need \$${downPayment - player!.cash} more',
                      style: TextStyle(
                        fontSize: 12,
                        color: canAfford ? mainColor : Colors.red,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Pass'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: canAfford ? mainColor : Colors.grey,
          ),
          onPressed: canAfford
              ? () {
                  setState(() {
                    player!.cash -= downPayment;
                    final asset = Asset(
                      name: deal['name'],
                      type: deal['type'],
                      purchasePrice: deal['cost'],
                      cashFlow: deal['cashFlow'] ?? 0,
                      shares: deal['shares'],
                      company: deal['company'],
                      loanAmount: loanAmount,
                    );
                    player!.assets.add(asset);

                    // Add net cash flow to passive income
                    if (deal['cashFlow'] != null) {
                      player!.passiveIncome += netCashFlow;
                    }

                    // Add loan to liabilities if financed
                    if (loanAmount > 0) {
                      player!.liabilities.add(
                        Liability(
                          name: '${deal['name']} Loan',
                          totalAmount: loanAmount,
                          monthlyPayment: loanPayment,
                          type: 'mortgage',
                        ),
                      );
                      player!.expenses += loanPayment;
                    }

                    gameLog.insert(
                      0,
                      '✅ Bought ${deal['name']} (Down: \$${downPayment}${loanAmount > 0 ? ", Loan: \$${loanAmount}" : ""})',
                    );
                  });
                  Navigator.pop(context);
                }
              : null,
          child: Text('Buy', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }

  Widget _buildDealRow(String label, String value, {Color? color}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 14)),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: color ?? Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  void _showFinancialStatementDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Financial Statement'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Income Statement
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.account_balance, size: 18, color: mainColor),
                        SizedBox(width: 8),
                        Text(
                          'INCOME STATEMENT',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    Divider(),
                    Text(
                      'Income',
                      style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                    ),
                    _buildDealRow('Salary', '\$${player!.salary}'),
                    _buildDealRow(
                      'Passive Income',
                      '\$${player!.passiveIncome}',
                      color: mainColor,
                    ),
                    _buildDealRow(
                      'Total Income',
                      '\$${player!.calculateTotalIncome()}',
                      color: Colors.green[700],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Expenses',
                      style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                    ),
                    _buildDealRow(
                      'Total Expenses',
                      '\$${player!.expenses}',
                      color: Colors.red,
                    ),
                    SizedBox(height: 8),
                    Container(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Colors.grey[400]!),
                        ),
                      ),
                      child: _buildDealRow(
                        'Monthly Cash Flow',
                        '\$${player!.calculateNetCashFlow()}',
                        color: player!.calculateNetCashFlow() > 0
                            ? mainColor
                            : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),
              // Balance Sheet
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.business_center,
                          size: 18,
                          color: Colors.blue[700],
                        ),
                        SizedBox(width: 8),
                        Text(
                          'BALANCE SHEET',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    Divider(),
                    Text(
                      'Assets',
                      style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                    ),
                    _buildDealRow(
                      'Cash on Hand',
                      '\$${player!.cash}',
                      color: mainColor,
                    ),
                    _buildDealRow(
                      'Total Properties',
                      '${player!.assets.length}',
                    ),
                    if (player!.assets.isNotEmpty)
                      _buildDealRow(
                        'Asset Value',
                        '\$${player!.assets.fold<int>(0, (sum, a) => sum + a.currentValue)}',
                      ),
                    SizedBox(height: 8),
                    Text(
                      'Liabilities',
                      style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                    ),
                    _buildDealRow(
                      'Total Debts',
                      '${player!.liabilities.length}',
                    ),
                    if (player!.liabilities.isNotEmpty)
                      _buildDealRow(
                        'Debt Amount',
                        '\$${player!.liabilities.fold<int>(0, (sum, l) => sum + l.totalAmount)}',
                        color: Colors.red,
                      ),
                    if (player!.liabilities.isNotEmpty)
                      _buildDealRow(
                        'Debt Payments/mo',
                        '\$${player!.liabilities.fold<int>(0, (sum, l) => sum + l.monthlyPayment)}',
                        color: Colors.red[300],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAssetsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.business_center, color: mainColor),
            SizedBox(width: 8),
            Text('Your Portfolio'),
          ],
        ),
        content: player!.assets.isEmpty
            ? Container(
                padding: EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.inbox, size: 60, color: Colors.grey[400]),
                    SizedBox(height: 16),
                    Text(
                      'No assets yet!',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Start buying opportunities to build your portfolio',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Summary
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: mainColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total Assets',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[700],
                                ),
                              ),
                              Text(
                                '${player!.assets.length}',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: mainColor,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Monthly Income',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[700],
                                ),
                              ),
                              Text(
                                '\$${player!.passiveIncome}',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: mainColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 12),
                    ...player!.assets.map((asset) {
                      // Update stock market value
                      if (asset.type == 'Stock') {
                        _updateStockValue(asset);
                      }

                      final gain = asset.currentValue - asset.purchasePrice;
                      final gainPercent = ((gain / asset.purchasePrice) * 100)
                          .toStringAsFixed(1);
                      final isProfit = gain >= 0;

                      return Card(
                        margin: EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: () {
                            Navigator.pop(context);
                            _showAssetDetailsDialog(asset);
                          },
                          child: Padding(
                            padding: EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: _getAssetColor(
                                          asset.type,
                                        ).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        _getAssetIcon(asset.type),
                                        color: _getAssetColor(asset.type),
                                        size: 20,
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            asset.name,
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                          if (asset.company != null)
                                            Text(
                                              asset.company!,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '\$${asset.currentValue}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        if (asset.type == 'Stock')
                                          Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isProfit
                                                  ? Colors.green[50]
                                                  : Colors.red[50],
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              '${isProfit ? '+' : ''}$gainPercent%',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: isProfit
                                                    ? Colors.green[700]
                                                    : Colors.red[700],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                                if (asset.cashFlow > 0)
                                  Padding(
                                    padding: EdgeInsets.only(top: 8),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.trending_up,
                                          size: 14,
                                          color: mainColor,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Cash Flow: \$${asset.cashFlow}/month',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: mainColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  void _updateStockValue(Asset asset) {
    // Simulate realistic stock market fluctuations
    final random = Random();
    final changePercent = (random.nextDouble() * 0.4) - 0.2; // -20% to +20%
    asset.currentValue = (asset.purchasePrice * (1 + changePercent))
        .toInt()
        .clamp(
          (asset.purchasePrice * 0.5).toInt(),
          (asset.purchasePrice * 2).toInt(),
        );
  }

  IconData _getAssetIcon(String type) {
    switch (type) {
      case 'Stock':
        return Icons.show_chart;
      case 'Real Estate':
        return Icons.home;
      case 'Business':
        return Icons.business;
      default:
        return Icons.attach_money;
    }
  }

  Color _getAssetColor(String type) {
    switch (type) {
      case 'Stock':
        return Color(0xFF2196F3);
      case 'Real Estate':
        return Color(0xFF4CAF50);
      case 'Business':
        return Color(0xFFFF9800);
      default:
        return Colors.grey;
    }
  }

  void _showAssetDetailsDialog(Asset asset) {
    final gain = asset.currentValue - asset.purchasePrice;
    final gainPercent = ((gain / asset.purchasePrice) * 100).toStringAsFixed(1);
    final isProfit = gain >= 0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(asset.name),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _getAssetColor(asset.type).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      _getAssetIcon(asset.type),
                      color: _getAssetColor(asset.type),
                    ),
                    SizedBox(width: 12),
                    Text(
                      asset.type,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _getAssetColor(asset.type),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),
              _buildDealRow('Purchase Price', '\$${asset.purchasePrice}'),
              _buildDealRow('Current Value', '\$${asset.currentValue}'),
              _buildDealRow(
                'Gain/Loss',
                '${isProfit ? '+' : ''}\$${gain} ($gainPercent%)',
                color: isProfit ? Colors.green[700] : Colors.red[700],
              ),
              if (asset.cashFlow > 0) Divider(),
              if (asset.cashFlow > 0)
                _buildDealRow(
                  'Monthly Cash Flow',
                  '\$${asset.cashFlow}',
                  color: mainColor,
                ),
              if (asset.shares != null)
                _buildDealRow('Shares', '${asset.shares}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Keep'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isProfit ? mainColor : Colors.orange,
            ),
            onPressed: () {
              Navigator.pop(context);
              _confirmSellAsset(asset);
            },
            child: Text('Sell', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmSellAsset(Asset asset) {
    final gain = asset.currentValue - asset.purchasePrice;
    final isProfit = gain >= 0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Sell Asset?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to sell ${asset.name}?',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isProfit ? Colors.green[50] : Colors.red[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('You\'ll receive:'),
                      Text(
                        '\$${asset.currentValue}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Profit/Loss:'),
                      Text(
                        '${isProfit ? '+' : ''}\$${gain}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isProfit ? Colors.green[700] : Colors.red[700],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (asset.cashFlow > 0)
              Padding(
                padding: EdgeInsets.only(top: 12),
                child: Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange[50],
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber, size: 16, color: Colors.orange),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'You\'ll lose \$${asset.cashFlow}/month passive income',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.orange[900],
                          ),
                        ),
                      ),
                    ],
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
            style: ElevatedButton.styleFrom(
              backgroundColor: isProfit ? mainColor : Colors.orange,
            ),
            onPressed: () {
              setState(() {
                player!.cash += asset.currentValue;
                player!.passiveIncome -= asset.cashFlow;
                player!.assets.remove(asset);
                gameLog.insert(
                  0,
                  '💵 Sold ${asset.name} for \$${asset.currentValue} (${isProfit ? 'Profit' : 'Loss'}: ${isProfit ? '+' : ''}\$${gain})',
                );
              });
              Navigator.pop(context);
            },
            child: Text('Confirm Sell', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('How to Play'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'OBJECTIVE',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Text(
                '\n1. Build passive income > expenses to escape the Rat Race\n2. Enter the Fast Track\n3. Achieve your dream goal\n',
              ),
              Text(
                'GAME SPACES',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Text(
                '\n💵 Payday: Receive income\n💼 Opportunity: Buy assets\n📈 Market: Sell assets\n🛍️ Doodad: Spend money\n❤️ Charity: Donate for bonus\n👶 Baby: Increase expenses\n😱 Downsized: Reduce salary\n',
              ),
              Text(
                'TIPS',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Text(
                '\n• Focus on cash-flowing assets\n• Calculate ROI before buying\n• Manage your expenses\n• Use charity bonus wisely',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Got it!'),
          ),
        ],
      ),
    );
  }

  int _getDreamCost(String dream) {
    return Dreams.costs[dream] ?? 100000;
  }

  // Game spaces configuration
  final List<Map<String, dynamic>> _ratRaceSpaces = [
    {'name': 'Start', 'type': 'payday'},
    {'name': 'Small Deal', 'type': 'opportunity', 'size': 'small'},
    {'name': 'Doodad', 'type': 'doodad'},
    {'name': 'Market', 'type': 'market'},
    {'name': 'Small Deal', 'type': 'opportunity', 'size': 'small'},
    {'name': 'Payday', 'type': 'payday'},
    {'name': 'Charity', 'type': 'charity'},
    {'name': 'Big Deal', 'type': 'opportunity', 'size': 'big'},
    {'name': 'Doodad', 'type': 'doodad'},
    {'name': 'Market', 'type': 'market'},
    {'name': 'Small Deal', 'type': 'opportunity', 'size': 'small'},
    {'name': 'Payday', 'type': 'payday'},
    {'name': 'Baby', 'type': 'baby'},
    {'name': 'Big Deal', 'type': 'opportunity', 'size': 'big'},
    {'name': 'Doodad', 'type': 'doodad'},
    {'name': 'Market', 'type': 'market'},
    {'name': 'Small Deal', 'type': 'opportunity', 'size': 'small'},
    {'name': 'Payday', 'type': 'payday'},
    {'name': 'Downsized', 'type': 'downsized'},
    {'name': 'Big Deal', 'type': 'opportunity', 'size': 'big'},
    {'name': 'Doodad', 'type': 'doodad'},
    {'name': 'Market', 'type': 'market'},
    {'name': 'Small Deal', 'type': 'opportunity', 'size': 'small'},
    {'name': 'Payday', 'type': 'payday'},
  ];

  final List<Map<String, dynamic>> _fastTrackSpaces = [
    {'name': 'Big Deal', 'type': 'opportunity', 'size': 'big'},
    {'name': 'Market', 'type': 'market'},
    {'name': 'Dream', 'type': 'dream'},
    {'name': 'Big Deal', 'type': 'opportunity', 'size': 'big'},
    {'name': 'Market', 'type': 'market'},
    {'name': 'Dream', 'type': 'dream'},
  ];

  // Deal cards - More realistic and balanced options
  final List<Map<String, dynamic>> _smallDeals = [
    // Affordable Stocks
    {
      'name': 'Apple Stock (5 shares)',
      'type': 'Stock',
      'cost': 500,
      'cashFlow': 10,
      'shares': 5,
      'company': 'AAPL',
    },
    {
      'name': 'Tesla Stock (3 shares)',
      'type': 'Stock',
      'cost': 600,
      'cashFlow': 0,
      'shares': 3,
      'company': 'TSLA',
    },
    {
      'name': 'Microsoft Stock (4 shares)',
      'type': 'Stock',
      'cost': 800,
      'cashFlow': 15,
      'shares': 4,
      'company': 'MSFT',
    },
    {
      'name': 'Amazon Stock (2 shares)',
      'type': 'Stock',
      'cost': 400,
      'cashFlow': 0,
      'shares': 2,
      'company': 'AMZN',
    },
    {
      'name': 'Google Stock (3 shares)',
      'type': 'Stock',
      'cost': 700,
      'cashFlow': 0,
      'shares': 3,
      'company': 'GOOGL',
    },
    {
      'name': 'Coca-Cola Stock (10 shares)',
      'type': 'Stock',
      'cost': 600,
      'cashFlow': 20,
      'shares': 10,
      'company': 'KO',
    },
    {
      'name': 'Dividend ETF',
      'type': 'Stock',
      'cost': 1000,
      'cashFlow': 30,
      'shares': 10,
      'company': 'VYM',
    },

    // Small Real Estate
    {
      'name': 'Parking Lot',
      'type': 'Real Estate',
      'cost': 5000,
      'cashFlow': 100,
    },
    {
      'name': 'Storage Unit',
      'type': 'Real Estate',
      'cost': 8000,
      'cashFlow': 150,
    },
    {
      'name': 'Small Land Plot',
      'type': 'Real Estate',
      'cost': 12000,
      'cashFlow': 200,
    },
    {
      'name': 'Condo Unit',
      'type': 'Real Estate',
      'cost': 25000,
      'cashFlow': 400,
    },
    {
      'name': '1BR Apartment',
      'type': 'Real Estate',
      'cost': 30000,
      'cashFlow': 500,
    },

    // Small Businesses
    {
      'name': 'Vending Machine',
      'type': 'Business',
      'cost': 3000,
      'cashFlow': 80,
    },
    {'name': 'ATM Machine', 'type': 'Business', 'cost': 4000, 'cashFlow': 100},
    {
      'name': 'Food Cart License',
      'type': 'Business',
      'cost': 8000,
      'cashFlow': 200,
    },
    {'name': 'Online Store', 'type': 'Business', 'cost': 2000, 'cashFlow': 150},

    // Negative Cash Flow (Skip recommended)
    {
      'name': 'Vacant Lot',
      'type': 'Real Estate',
      'cost': 10000,
      'cashFlow': -50, // Maintenance/taxes
    },
    {
      'name': 'Fixer-Upper House',
      'type': 'Real Estate',
      'cost': 15000,
      'cashFlow': -100, // Repairs needed
    },
  ];

  final List<Map<String, dynamic>> _bigDeals = [
    // Growth Stocks
    {
      'name': 'Tesla Stock (20 shares)',
      'type': 'Stock',
      'cost': 4000,
      'cashFlow': 0,
      'shares': 20,
      'company': 'TSLA',
    },
    {
      'name': 'NVIDIA Stock (15 shares)',
      'type': 'Stock',
      'cost': 6000,
      'cashFlow': 10,
      'shares': 15,
      'company': 'NVDA',
    },
    {
      'name': 'Meta Stock (25 shares)',
      'type': 'Stock',
      'cost': 8000,
      'cashFlow': 0,
      'shares': 25,
      'company': 'META',
    },

    // Real Estate
    {
      'name': '2BR/1BA House',
      'type': 'Real Estate',
      'cost': 45000,
      'cashFlow': 600,
    },
    {
      'name': 'Small Apartment',
      'type': 'Real Estate',
      'cost': 35000,
      'cashFlow': 500,
    },
    {'name': 'Duplex', 'type': 'Real Estate', 'cost': 60000, 'cashFlow': 800},
    {'name': '4-Plex', 'type': 'Real Estate', 'cost': 80000, 'cashFlow': 1200},
    {
      'name': 'Apartment Complex',
      'type': 'Real Estate',
      'cost': 150000,
      'cashFlow': 2000,
    },
    {
      'name': 'Shopping Center',
      'type': 'Real Estate',
      'cost': 300000,
      'cashFlow': 4000,
    },

    // Businesses
    {'name': 'Laundromat', 'type': 'Business', 'cost': 50000, 'cashFlow': 800},
    {'name': 'Car Wash', 'type': 'Business', 'cost': 75000, 'cashFlow': 1200},
    {
      'name': 'Franchise Restaurant',
      'type': 'Business',
      'cost': 100000,
      'cashFlow': 1500,
    },
    {
      'name': 'Gas Station',
      'type': 'Business',
      'cost': 120000,
      'cashFlow': 1800,
    },
    {
      'name': 'Pizza Shop',
      'type': 'Business',
      'cost': 100000,
      'cashFlow': 1500,
    },

    // Negative Cash Flow (Avoid unless strategic)
    {
      'name': 'Mall Retail Space',
      'type': 'Real Estate',
      'cost': 50000,
      'cashFlow': -200, // High overhead, no tenant
    },
    {
      'name': 'Struggling Business',
      'type': 'Business',
      'cost': 40000,
      'cashFlow': -300, // Losing money, needs turnaround
    },
  ];
}

// Game Models
class GamePlayer {
  String profession;
  int salary;
  int expenses;
  int cash;
  int passiveIncome = 0;
  List<Asset> assets = [];
  List<Liability> liabilities = [];
  int babies = 0;
  int downsizedTurns = 0;
  String? dream;

  GamePlayer({
    required this.profession,
    required this.salary,
    required this.expenses,
    required this.cash,
  });

  factory GamePlayer.fromProfession(String professionName) {
    final prof = Professions.all.firstWhere((p) => p['name'] == professionName);
    final player = GamePlayer(
      profession: professionName,
      salary: prof['salary'],
      expenses: prof['expenses'],
      cash: prof['cash'],
    );

    // Add starting liabilities (included in initial expenses)
    player.liabilities = [
      Liability(
        name: 'Home Mortgage',
        totalAmount: prof['mortgage'] ?? 50000,
        monthlyPayment: (prof['mortgage'] ?? 50000) ~/ 100, // ~1% monthly
        type: 'mortgage',
      ),
      Liability(
        name: 'Car Loan',
        totalAmount: prof['carLoan'] ?? 5000,
        monthlyPayment: (prof['carLoan'] ?? 5000) ~/ 20, // ~5% monthly
        type: 'loan',
      ),
      Liability(
        name: 'Credit Card',
        totalAmount: prof['creditCard'] ?? 2000,
        monthlyPayment: (prof['creditCard'] ?? 2000) ~/ 10, // ~10% monthly
        type: 'creditCard',
      ),
    ];

    return player;
  }

  int calculateTotalIncome() {
    return (downsizedTurns > 0 ? salary ~/ 2 : salary) + passiveIncome;
  }

  int calculateNetCashFlow() {
    return calculateTotalIncome() - expenses;
  }
}

class Asset {
  String name;
  String type;
  int purchasePrice;
  int cashFlow;
  int? shares; // For stocks
  String? company; // Stock ticker
  int currentValue; // Market value (changes for stocks)
  int? loanAmount; // For financed assets

  Asset({
    required this.name,
    required this.type,
    required this.purchasePrice,
    required this.cashFlow,
    this.shares,
    this.company,
    int? currentValue,
    this.loanAmount,
  }) : currentValue = currentValue ?? purchasePrice;
}

class Liability {
  String name;
  int totalAmount;
  int monthlyPayment;
  String type; // 'loan', 'creditCard', 'mortgage'

  Liability({
    required this.name,
    required this.totalAmount,
    required this.monthlyPayment,
    required this.type,
  });
}

// Static Data
class Professions {
  static final List<Map<String, dynamic>> all = [
    {
      'name': 'Teacher',
      'salary': 3000,
      'expenses': 2000,
      'cash': 400,
      'mortgage': 40000,
      'carLoan': 3000,
      'creditCard': 1500,
      'icon': Icons.school,
    },
    {
      'name': 'Engineer',
      'salary': 4500,
      'expenses': 3200,
      'cash': 1000,
      'mortgage': 60000,
      'carLoan': 5000,
      'creditCard': 2000,
      'icon': Icons.engineering,
    },
    {
      'name': 'Nurse',
      'salary': 3500,
      'expenses': 2400,
      'cash': 600,
      'mortgage': 45000,
      'carLoan': 4000,
      'creditCard': 1800,
      'icon': Icons.local_hospital,
    },
    {
      'name': 'Lawyer',
      'salary': 7500,
      'expenses': 6000,
      'cash': 1500,
      'mortgage': 100000,
      'carLoan': 8000,
      'creditCard': 4000,
      'icon': Icons.gavel,
    },
    {
      'name': 'Doctor',
      'salary': 12000,
      'expenses': 9500,
      'cash': 3000,
      'mortgage': 150000,
      'carLoan': 10000,
      'creditCard': 6000,
      'icon': Icons.medical_services,
    },
  ];
}

class Dreams {
  static final List<String> all = [
    'Buy a Yacht',
    'Start a Charity',
    'World Travel',
    'Luxury Villa',
    'Private Jet',
    'Island Resort',
  ];

  static final Map<String, int> costs = {
    'Buy a Yacht': 100000,
    'Start a Charity': 75000,
    'World Travel': 50000,
    'Luxury Villa': 150000,
    'Private Jet': 200000,
    'Island Resort': 250000,
  };
}
