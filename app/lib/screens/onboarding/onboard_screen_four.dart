import 'package:app/configs/config.dart';
import 'package:app/services/onboarding_service.dart';
import 'package:flutter/material.dart';

class OnboardScreenFour extends StatefulWidget {
  final int currentStep;
  final int totalSteps;

  const OnboardScreenFour({
    super.key,
    this.currentStep = 4,
    this.totalSteps = 10,
  });

  @override
  State<OnboardScreenFour> createState() => _OnboardScreenFourState();
}

class _OnboardScreenFourState extends State<OnboardScreenFour> {
  int monthlyAmount = 5000;
  final int incrementValue = 100;
  final int minAmount = 0;
  final int maxAmount = 100000;

  void _incrementAmount() {
    setState(() {
      if (monthlyAmount < maxAmount) {
        monthlyAmount += incrementValue;
      }
    });
  }

  void _decrementAmount() {
    setState(() {
      if (monthlyAmount > minAmount) {
        monthlyAmount -= incrementValue;
      }
    });
  }

  String _formatAmount(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: Row(
          children: List.generate(widget.totalSteps, (index) {
            return Expanded(
              child: Container(
                height: 8,
                margin: EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: index < widget.currentStep
                      ? mainColor
                      : Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          }),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pushNamed(context, '/onboard-screen-five');
            },
            child: Text(
              'Skip',
              style: TextStyle(
                color: mainColor,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              SizedBox(height: 60),
              Text(
                "How much money are\nyou making monthly?",
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
              Spacer(),
              Text(
                "Monthly Amount",
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: Icon(Icons.remove, color: Colors.black87, size: 28),
                      onPressed: _decrementAmount,
                    ),
                  ),
                  SizedBox(width: 30),
                  Text(
                    "\$${_formatAmount(monthlyAmount)}",
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: mainColor,
                      letterSpacing: -1,
                    ),
                  ),
                  SizedBox(width: 30),
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: Icon(Icons.add, color: Colors.black87, size: 28),
                      onPressed: _incrementAmount,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 40),
              Text(
                "Please enter your net income amount",
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
              Spacer(),
              InkWell(
                onTap: () {
                  OnboardingService().updateField(
                    'monthlyIncome',
                    monthlyAmount,
                  );
                  Navigator.pushNamed(context, '/onboard-screen-five');
                },
                child: Container(
                  width: double.infinity,
                  height: 56,
                  decoration: BoxDecoration(
                    color: mainColor,
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Continue",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward, color: Colors.white, size: 20),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
