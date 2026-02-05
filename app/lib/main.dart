import 'package:app/screens/AI_chat_screen/ai_chat_screen.dart';
import 'package:app/screens/budget_plan_screen/budget_plan_screen.dart';
import 'package:app/screens/cashflow_game_screen/cashflow_game_screen.dart';
import 'package:app/screens/dashboard_screen/dashboard_screen.dart';
import 'package:app/screens/forgetpassword/forgetpassword.dart';
import 'package:app/screens/forgetpassword/sucessreset.dart';
import 'package:app/screens/login/login_screen.dart';
import 'package:app/screens/onboarding/onboard_screen_eight.dart';
import 'package:app/screens/onboarding/onboard_screen_five.dart';
import 'package:app/screens/onboarding/onboard_screen_four.dart';
import 'package:app/screens/onboarding/onboard_screen_nine.dart';
import 'package:app/screens/onboarding/onboard_screen_one.dart';
import 'package:app/screens/onboarding/onboard_screen_seven.dart';
import 'package:app/screens/onboarding/onboard_screen_six.dart';
import 'package:app/screens/onboarding/onboard_screen_ten.dart';
import 'package:app/screens/onboarding/onboard_screen_three.dart';
import 'package:app/screens/onboarding/onboard_screen_two.dart';
import 'package:app/screens/register/register.dart';
import 'package:app/screens/splash/splash_screen.dart';
import 'package:app/screens/welcome_screen/welcome_screen_one.dart';
import 'package:app/screens/welcome_screen/welcome_screen_two.dart';
import 'package:flutter/material.dart';

import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MatrixApp());
}

class MatrixApp extends StatelessWidget {
  const MatrixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Project Matrix',
      routes: {
        '/splash': (context) => SplashScreen(),
        '/welcome-screen-one': (context) => WelcomeScreenOne(),
        '/welcome-screen-two': (context) => WelcomeScreenTwo(),
        '/login': (context) => LoginScreen(),
        '/forget-password': (context) => Forgetpassword(),
        '/sucess-reset': (context) => Sucessreset(),
        '/register': (context) => Register(),
        '/onboard-screen-one': (context) => OnboardScreenOne(),
        '/onboard-screen-two': (context) => OnboardScreenTwo(),
        '/onboard-screen-three': (context) => OnboardScreenThree(),
        '/onboard-screen-four': (context) => OnboardScreenFour(),
        '/onboard-screen-five': (context) => OnboardScreenFive(),
        '/onboard-screen-six': (context) => OnboardScreenSix(),
        '/onboard-screen-seven': (context) => OnboardScreenSeven(),
        '/onboard-screen-eight': (context) => OnboardScreenEight(),
        '/onboard-screen-nine': (context) => OnboardScreenNine(),
        '/onboard-screen-ten': (context) => OnboardScreenTen(),
        '/dashboard': (context) => DashboardScreen(),
        '/budget': (context) => BudgetPlanScreen(),
        '/game': (context) => CashflowGameScreen(),
        '/ai-chat': (context) => AiChatScreen(),
      },
      home: const SplashScreen(),
    );
  }
}
