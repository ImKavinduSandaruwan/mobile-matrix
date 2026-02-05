import 'package:app/configs/config.dart';
import 'package:app/services/onboarding_service.dart';
import 'package:flutter/material.dart';

class OnboardScreenNine extends StatefulWidget {
  final int currentStep;
  final int totalSteps;

  const OnboardScreenNine({
    super.key,
    this.currentStep = 9,
    this.totalSteps = 10,
  });

  @override
  State<OnboardScreenNine> createState() => _OnboardScreenNineState();
}

class _OnboardScreenNineState extends State<OnboardScreenNine> {
  int selectedNumber = 5;
  final List<int> numbers = [1, 2, 3, 4, 5];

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
              Navigator.pushNamed(context, '/onboard-screen-ten');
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
              SizedBox(height: 40),
              Text(
                "Do you have any\nfinancial dependents?",
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
              Spacer(),
              Text(
                "$selectedNumber",
                style: TextStyle(
                  fontSize: 120,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                  height: 1,
                ),
              ),
              SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: numbers.map((number) {
                  bool isSelected = selectedNumber == number;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          selectedNumber = number;
                        });
                      },
                      borderRadius: BorderRadius.circular(25),
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.grey[100] : Colors.white,
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(
                            color: isSelected
                                ? Colors.grey[300]!
                                : Colors.transparent,
                            width: 1,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            "$number",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? Colors.black87
                                  : Colors.grey[400],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              SizedBox(height: 40),
              Text(
                "I have $selectedNumber people who depends on me financially.",
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
              Spacer(),
              InkWell(
                onTap: () {
                  OnboardingService().updateField(
                    'numberOfDependents',
                    selectedNumber,
                  );
                  Navigator.pushNamed(context, '/onboard-screen-ten');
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
