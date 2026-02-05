import 'package:app/configs/config.dart';
import 'package:app/services/onboarding_service.dart';
import 'package:flutter/material.dart';

class OnboardScreenSix extends StatefulWidget {
  final int currentStep;
  final int totalSteps;

  const OnboardScreenSix({
    super.key,
    this.currentStep = 6,
    this.totalSteps = 10,
  });

  @override
  State<OnboardScreenSix> createState() => _OnboardScreenSixState();
}

class _OnboardScreenSixState extends State<OnboardScreenSix> {
  List<String> selectedCategories = ['Rent', 'Grocery', 'Education'];
  final int maxSelection = 3;

  final List<Map<String, dynamic>> categories = [
    {'icon': Icons.tv_outlined, 'label': 'Entertainment'},
    {'icon': Icons.home_outlined, 'label': 'Rent'},
    {'icon': Icons.wifi, 'label': 'Utility'},
    {'icon': Icons.shopping_cart_outlined, 'label': 'Grocery'},
    {'icon': Icons.receipt_outlined, 'label': 'Bill'},
    {'icon': Icons.calendar_today_outlined, 'label': 'Subscription'},
    {'icon': Icons.settings_outlined, 'label': 'Other'},
    {'icon': Icons.school_outlined, 'label': 'Education'},
  ];

  void _toggleCategory(String category) {
    setState(() {
      if (selectedCategories.contains(category)) {
        selectedCategories.remove(category);
      } else {
        if (selectedCategories.length < maxSelection) {
          selectedCategories.add(category);
        }
      }
    });
  }

  Color _getCategoryColor(String category) {
    if (!selectedCategories.contains(category)) {
      return Colors.grey[300]!;
    }

    int index = selectedCategories.indexOf(category);
    switch (index) {
      case 0:
        return Color(0xFFEF4444); // Red
      case 1:
        return Color(0xFFF59E0B); // Orange
      case 2:
        return mainColor; // Green
      default:
        return mainColor;
    }
  }

  Color _getCategoryBackgroundColor(String category) {
    if (!selectedCategories.contains(category)) {
      return Colors.white;
    }

    int index = selectedCategories.indexOf(category);
    switch (index) {
      case 0:
        return Color(0xFFFEE2E2); // Light red
      case 1:
        return Color(0xFFFEF3C7); // Light orange
      case 2:
        return Color(0xFFECFCCB); // Light green
      default:
        return Color(0xFFECFCCB);
    }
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
              Navigator.pushNamed(context, '/onboard-screen-seven');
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
                "What categories do you\nspend the most on?",
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 50),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: categories.map((category) {
                  String label = category['label'];
                  bool isSelected = selectedCategories.contains(label);

                  return InkWell(
                    onTap: () => _toggleCategory(label),
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: _getCategoryBackgroundColor(label),
                        border: Border.all(
                          color: _getCategoryColor(label),
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            category['icon'],
                            size: 20,
                            color: isSelected
                                ? _getCategoryColor(label)
                                : Colors.grey[700],
                          ),
                          SizedBox(width: 8),
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? _getCategoryColor(label)
                                  : Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              SizedBox(height: 40),
              Text(
                "Please pick 3 most expensive categories.",
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
              Spacer(),
              InkWell(
                onTap: () {
                  OnboardingService().updateField(
                    'spendingCategories',
                    selectedCategories,
                  );
                  Navigator.pushNamed(context, '/onboard-screen-seven');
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
                  OnboardingService().updateField('spendingCategories', []);
                  Navigator.pushNamed(context, '/onboard-screen-seven');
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
                        "None of the above",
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
