import 'package:app/configs/config.dart';
import 'package:app/services/onboarding_service.dart';
import 'package:flutter/material.dart';

class OnboardScreenEight extends StatefulWidget {
  final int currentStep;
  final int totalSteps;

  const OnboardScreenEight({
    super.key,
    this.currentStep = 8,
    this.totalSteps = 10,
  });

  @override
  State<OnboardScreenEight> createState() => _OnboardScreenEightState();
}

class _OnboardScreenEightState extends State<OnboardScreenEight> {
  int? selectedGoal = 3; // Home Ownership is selected by default

  final List<Map<String, dynamic>> goals = [
    {'icon': Icons.credit_card_outlined, 'label': 'Pay off debt'},
    {'icon': Icons.trending_up_outlined, 'label': 'Grow my money'},
    {'icon': Icons.savings_outlined, 'label': 'Build or grow savings'},
    {'icon': Icons.home_outlined, 'label': 'Home Ownership'},
    {'icon': Icons.park_outlined, 'label': 'Retirement'},
    {'icon': Icons.trending_down_outlined, 'label': 'Reduce Spending'},
    {'icon': Icons.help_outline, 'label': 'I have Other Goals'},
  ];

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
              Navigator.pushNamed(context, '/onboard-screen-nine');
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
              SizedBox(height: 20),
              Text(
                "Do you have a specific\nfinancial goal in mind?",
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 40),
              Expanded(
                child: ListView.builder(
                  itemCount: goals.length,
                  itemBuilder: (context, index) {
                    bool isSelected = selectedGoal == index;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            selectedGoal = index;
                          });
                        },
                        borderRadius: BorderRadius.circular(15),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 18,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Color(0xffECFCCB)
                                : Colors.white,
                            border: Border.all(
                              color: isSelected ? mainColor : Colors.grey[300]!,
                              width: isSelected ? 2 : 1,
                            ),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                goals[index]['icon'],
                                size: 28,
                                color: Colors.black87,
                              ),
                              SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  goals[index]['label'],
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Icon(Icons.check, color: mainColor, size: 24),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 20),
              InkWell(
                onTap: () {
                  if (selectedGoal != null) {
                    OnboardingService().updateField(
                      'financialGoal',
                      goals[selectedGoal!]['label'],
                    );
                  }
                  Navigator.pushNamed(context, '/onboard-screen-nine');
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
