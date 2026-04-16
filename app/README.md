# Project Matrix — Financial Companion App

A Flutter-based personal finance application with AI-powered analysis, budgeting, and a cashflow learning game. Backed by Firebase Auth + Firestore.

## Overall App Flow

[main.dart](lib/main.dart) boots Firebase → [SplashScreen](lib/screens/splash/splash_screen.dart) checks auth state:

- Logged-in user → `/dashboard`
- Not logged-in → `/welcome-screen-one` → welcome-two → login / register

### Entry path

1. **Register** ([register.dart](lib/screens/register/register.dart)) — creates Firebase Auth user, writes `users/{uid}` with `fullName`, `email`, `uid`, timestamps, then pushes `/onboard-screen-one`.
2. **Onboarding 1 → 10** — collects profile answers (see table below), saves to Firestore, then routes to `/login`.
3. **Login** ([login_screen.dart](lib/screens/login/login_screen.dart)) — signs in via Firebase Auth and routes to `/dashboard`.
4. **Dashboard** ([dashboard_screen.dart](lib/screens/dashboard_screen/dashboard_screen.dart)) — reads `users/{uid}` and `users/{uid}/onboarding/profile`. Bottom nav: **Home / Budget / Game / AI Chat**.

## Onboarding — Data Collected

Handled by [OnboardingService](lib/services/onboarding_service.dart), an in-memory singleton that buffers answers during the flow and writes them to `users/{uid}/onboarding/profile` at the end. Every screen has a **Skip** action and a 10-step progress bar.

| # | Screen | Field saved | Value |
|---|---|---|---|
| 1 | [one](lib/screens/onboarding/onboard_screen_one.dart) | `appPurpose` | control budget / save money / AI companion / track expenses / manage subscription / emergency fund / just trying |
| 2 | [two](lib/screens/onboarding/onboard_screen_two.dart) | `occupation` | free-text (≤100 chars) |
| 3 | [three](lib/screens/onboarding/onboard_screen_three.dart) | `incomeSource` | Salary / Business Income / Other / "Prefer not to say" |
| 4 | [four](lib/screens/onboarding/onboard_screen_four.dart) | `monthlyIncome` | int (Rs., 0–100,000, step 100) |
| 5 | [five](lib/screens/onboarding/onboard_screen_five.dart) | `monthlySavings` | int (same range) |
| 6 | [six](lib/screens/onboarding/onboard_screen_six.dart) | `spendingCategories` | up to 3 of: Entertainment, Rent, Utility, Grocery, Bill, Subscription, Other, Education |
| 7 | [seven](lib/screens/onboarding/onboard_screen_seven.dart) | `debtAmount` | int |
| 8 | [eight](lib/screens/onboarding/onboard_screen_eight.dart) | `financialGoal` | Pay off debt / Grow money / Build savings / Home Ownership / Retirement / Reduce Spending / Other |
| 9 | [nine](lib/screens/onboarding/onboard_screen_nine.dart) | `numberOfDependents` | 1–5 |
| 10 | [ten](lib/screens/onboarding/onboard_screen_ten.dart) | `hasEmergencyFund` | bool. Also writes `completed=true`, `completedAt`, and flips `onboardingCompleted=true` on the main user doc |

## AI Chat — Data Sent Before Execution

[ai_chat_screen.dart](lib/screens/AI_chat_screen/ai_chat_screen.dart)

1. **Pre-fill** — reads `users/{uid}/onboarding/profile` and populates four editable fields. Note: both `expenses` and `debt` currently map to `debtAmount` (no `expenses` is stored during onboarding).
2. **Verification view** — user reviews/edits:
   - Monthly Income
   - Monthly Expenses
   - Total Savings
   - Total Debt
   - Risk Tolerance slider (0.0–1.0 → Conservative / Moderate / Aggressive)
3. **Execute** — `POST http://10.67.120.223:8000/chat/analyze`:
   ```json
   {
     "financial_state": {
       "income": <number>,
       "expenses": <number>,
       "savings": <number>,
       "debt": <number>,
       "risk_tolerance": <0.0–1.0>
     }
   }
   ```
   Response returns `session_id` + `analysis`.
4. **Follow-up Q&A** — `POST /chat/ask` with `{ "session_id", "question" }`.

## Other Features

- **Budget Plan** ([budget_plan_screen.dart](lib/screens/budget_plan_screen/budget_plan_screen.dart)) — pulls `monthlyIncome` from the onboarding profile, lets the user allocate budgets across 13 default categories, and syncs to `users/{uid}/budget/plan` with a real-time listener.
- **Cashflow Game** ([cashflow_game_screen.dart](lib/screens/cashflow_game_screen/cashflow_game_screen.dart)) — standalone learning game: pick a profession and a dream, roll dice, track income/expenses/assets/liabilities. Plays local sound effects via `just_audio`.

## Firestore Schema

```
users/{uid}
  ├── fullName, email, uid, createdAt, updatedAt
  ├── onboardingCompleted: bool
  └── (subcollections)
      ├── onboarding/profile        → all onboarding fields + completedAt
      └── budget/plan                → budget categories + allocations
```

## Routes

Defined in [main.dart](lib/main.dart):

`/splash`, `/welcome-screen-one`, `/welcome-screen-two`, `/login`, `/register`, `/forget-password`, `/sucess-reset`, `/onboard-screen-one` … `/onboard-screen-ten`, `/dashboard`, `/budget`, `/game`, `/ai-chat`

## Getting Started

```bash
flutter pub get
flutter run
```

Requires a configured Firebase project (see [firebase_options.dart](lib/firebase_options.dart)) and the AI backend running at the host referenced in [ai_chat_screen.dart](lib/screens/AI_chat_screen/ai_chat_screen.dart).
