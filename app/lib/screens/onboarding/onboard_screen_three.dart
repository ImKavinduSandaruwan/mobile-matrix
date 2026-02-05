import 'package:app/configs/config.dart';
import 'package:app/services/onboarding_service.dart';
import 'package:flutter/material.dart';

class OnboardScreenThree extends StatefulWidget {
  final int currentStep;
  final int totalSteps;

  const OnboardScreenThree({
    super.key,
    this.currentStep = 3,
    this.totalSteps = 10,
  });

  @override
  State<OnboardScreenThree> createState() => _OnboardScreenThreeState();
}

class _OnboardScreenThreeState extends State<OnboardScreenThree> {
  int? selectedOption = 0; // Salary is selected by default

  final List<Map<String, dynamic>> incomeOptions = [
    {
      'title': 'Salary',
      'description': 'I work a full-time job and\nreceive a regular salary.',
      'illustration': '💼', // Placeholder for illustration
    },
    {
      'title': 'Business Income',
      'description': 'I have variable income from\nrunning my own business.',
      'illustration': '💰',
    },
    {
      'title': 'Other',
      'description': 'Not working, retired, or have\nan unconventional income.',
      'illustration': '📚',
    },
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
              Navigator.pushNamed(context, '/onboard-screen-four');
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
                "What is your primary\nsource of income?",
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 30),
              Expanded(
                child: ListView.builder(
                  itemCount: incomeOptions.length,
                  itemBuilder: (context, index) {
                    bool isSelected = selectedOption == index;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            selectedOption = index;
                          });
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(
                              color: isSelected ? mainColor : Colors.grey[300]!,
                              width: isSelected ? 2.5 : 1,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      incomeOptions[index]['title'],
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                      ),
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      incomeOptions[index]['description'],
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[600],
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 16),
                              Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Stack(
                                  children: [
                                    Center(
                                      child: Icon(
                                        index == 0
                                            ? Icons.laptop_mac
                                            : index == 1
                                            ? Icons.store
                                            : Icons.menu_book,
                                        size: 50,
                                        color: Colors.grey[400],
                                      ),
                                    ),
                                    if (isSelected)
                                      Positioned(
                                        top: 8,
                                        right: 8,
                                        child: Container(
                                          width: 28,
                                          height: 28,
                                          decoration: BoxDecoration(
                                            color: mainColor,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            Icons.check,
                                            color: Colors.white,
                                            size: 18,
                                          ),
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
                  },
                ),
              ),
              SizedBox(height: 20),
              InkWell(
                onTap: () {
                  if (selectedOption != null) {
                    OnboardingService().updateField(
                      'incomeSource',
                      incomeOptions[selectedOption!]['title'],
                    );
                  }
                  Navigator.pushNamed(context, '/onboard-screen-four');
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
              SizedBox(height: 12),
              InkWell(
                onTap: () {
                  OnboardingService().updateField(
                    'incomeSource',
                    'Prefer not to say',
                  );
                  Navigator.pushNamed(context, '/onboard-screen-four');
                },
                child: Container(
                  width: double.infinity,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: mainColor, width: 2),
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Prefer not to say",
                        style: TextStyle(
                          color: mainColor,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.close, color: mainColor, size: 20),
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
