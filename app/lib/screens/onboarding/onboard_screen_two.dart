import 'package:app/configs/config.dart';
import 'package:app/services/onboarding_service.dart';
import 'package:flutter/material.dart';

class OnboardScreenTwo extends StatefulWidget {
  final int currentStep;
  final int totalSteps;

  const OnboardScreenTwo({
    super.key,
    this.currentStep = 2,
    this.totalSteps = 10,
  });

  @override
  State<OnboardScreenTwo> createState() => _OnboardScreenTwoState();
}

class _OnboardScreenTwoState extends State<OnboardScreenTwo> {
  final TextEditingController _textController = TextEditingController();
  final int maxLength = 100;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _undoText() {
    // Simple undo - clear the text
    setState(() {
      _textController.clear();
    });
  }

  void _redoText() {
    // Redo functionality - can be enhanced with history
  }

  void _clearText() {
    setState(() {
      _textController.clear();
    });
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
              Navigator.pushNamed(context, '/onboard-screen-three');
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
                "What do you do for a\nliving?",
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 80),
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    TextField(
                      controller: _textController,
                      maxLength: maxLength,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Enter your description...',
                        hintStyle: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 16,
                        ),
                        border: InputBorder.none,
                        counterText: '',
                      ),
                      style: TextStyle(fontSize: 16, color: Colors.black87),
                      onChanged: (value) {
                        setState(() {});
                      },
                    ),
                    SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: IconButton(
                                icon: Icon(
                                  Icons.undo,
                                  color: Colors.black87,
                                  size: 22,
                                ),
                                onPressed: _undoText,
                              ),
                            ),
                            SizedBox(width: 12),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: IconButton(
                                icon: Icon(
                                  Icons.redo,
                                  color: Colors.black87,
                                  size: 22,
                                ),
                                onPressed: _redoText,
                              ),
                            ),
                            SizedBox(width: 12),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: IconButton(
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: Colors.black87,
                                  size: 22,
                                ),
                                onPressed: _clearText,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              color: Colors.grey[400],
                              size: 18,
                            ),
                            SizedBox(width: 6),
                            Text(
                              '${_textController.text.length}/$maxLength',
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Spacer(),
              InkWell(
                onTap: _textController.text.isEmpty
                    ? null
                    : () {
                        // Save occupation data
                        OnboardingService().updateField(
                          'occupation',
                          _textController.text.trim(),
                        );
                        Navigator.pushNamed(context, '/onboard-screen-three');
                      },
                child: Container(
                  width: double.infinity,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _textController.text.isEmpty
                        ? Colors.grey[300]
                        : mainColor,
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Continue",
                        style: TextStyle(
                          color: _textController.text.isEmpty
                              ? Colors.grey[400]
                              : Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(
                        Icons.arrow_forward,
                        color: _textController.text.isEmpty
                            ? Colors.grey[400]
                            : Colors.white,
                        size: 20,
                      ),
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
