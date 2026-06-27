# Flutter Personal Cash Budgeting App — Full Build Prompt

---

## ROLE & CONTEXT

You are an expert Flutter engineer and product designer building a **production-quality, single-user personal cash budgeting app** for Android. There is no backend, no bank account integration, and no server sync. All data is stored locally using **Hive**. The currency is **exclusively Indian Rupee (₹, INR)** — no currency selection, no multi-currency, no conversion. All amounts use Indian number formatting (`en_IN` locale: lakhs, crores).

The core concept is simple: the user logs cash received and cash spent. The app tracks the running balance, spending patterns, and category budgets. Nothing is assumed — the user starts at ₹0 and every rupee is accounted for by manual entry.

The UI must feel like it was designed by Apple — generous whitespace, SF-Pro-like typography via `Inter`, smooth physics-based animations, frosted glass effects, and a clean monochromatic-with-accent palette. Every screen must look like it belongs in a curated Dribbble portfolio.

**This is a real working app. No placeholder data, no hardcoded numbers, no lorem ipsum. Every calculation must be derived from real stored user data at runtime.**

---

## TECH STACK

```yaml
dependencies:
  flutter:
    sdk: flutter

  # Storage
  hive: ^2.2.3
  hive_flutter: ^1.1.0

  # State
  flutter_riverpod: ^2.5.1
  riverpod_annotation: ^2.3.5

  # Navigation
  go_router: ^14.0.0

  # Charts
  fl_chart: ^0.68.0

  # Animations
  flutter_animate: ^4.5.0

  # Auth — Native Android lock (PIN / pattern / biometric)
  local_auth: ^2.2.0

  # PDF generation + sharing
  pdf: ^3.10.8
  printing: ^5.12.0

  # Receipt photos
  image_picker: ^1.0.7
  path_provider: ^2.1.2

  # Sharing / export
  share_plus: ^7.2.2

  # Utilities
  intl: ^0.19.0
  uuid: ^4.4.0
  collection: ^1.18.0
  google_fonts: ^6.2.1
  confetti: ^0.7.0

dev_dependencies:
  hive_generator: ^2.0.1
  build_runner: ^2.4.11
  riverpod_generator: ^2.4.0
  custom_lint: ^0.6.4
  riverpod_lint: ^2.3.10
```

**Android setup for `local_auth`** — add to `android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.USE_BIOMETRIC"/>
<uses-permission android:name="android.permission.USE_FINGERPRINT"/>
```
Set `android:launchMode="singleTop"` on the main activity. Minimum SDK: 23.

**Android setup for `image_picker`** — add to `AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>
```

Run `flutter pub get` and `flutter pub run build_runner build --delete-conflicting-outputs` after defining all Hive models.

---

## ARCHITECTURE

Feature-first clean architecture:

```
lib/
├── core/
│   ├── theme/
│   │   ├── app_theme.dart
│   │   ├── app_colors.dart
│   │   └── app_text_styles.dart
│   ├── router/
│   │   └── app_router.dart          # GoRouter with onboarding + auth guard
│   ├── utils/
│   │   ├── finance_calculator.dart  # ALL financial logic — pure functions only
│   │   └── currency_formatter.dart  # INR formatting
│   ├── services/
│   │   ├── auth_service.dart        # local_auth wrapper
│   │   └── pdf_service.dart         # PDF generation
│   └── widgets/
│       ├── glass_card.dart
│       ├── app_button.dart
│       ├── amount_display.dart      # Animated ₹ counter
│       ├── section_header.dart
│       └── empty_state.dart
├── features/
│   ├── onboarding/
│   ├── auth/                        # App lock screen
│   ├── dashboard/
│   ├── transactions/
│   ├── presets/                     # Quick-add preset management
│   ├── budgets/
│   ├── analytics/
│   ├── planned/                     # Planned upcoming expenses
│   ├── review/                      # Monthly review
│   ├── categories/
│   └── settings/
├── models/
│   ├── transaction.dart
│   ├── split_item.dart
│   ├── budget.dart
│   ├── category.dart
│   ├── preset.dart
│   ├── planned_expense.dart
│   └── monthly_review.dart
├── providers/
└── main.dart
```

---

## DESIGN SYSTEM

### Color Palette

```dart
class AppColors {
  // Light mode
  static const primary        = Color(0xFF1C1C1E);
  static const accent         = Color(0xFF007AFF);
  static const accentGreen    = Color(0xFF34C759);
  static const accentRed      = Color(0xFFFF3B30);
  static const accentOrange   = Color(0xFFFF9500);
  static const accentPurple   = Color(0xFFAF52DE);   // Planned expenses
  static const background     = Color(0xFFF2F2F7);
  static const surface        = Color(0xFFFFFFFF);
  static const surfaceVariant = Color(0xFFF9F9F9);
  static const divider        = Color(0xFFE5E5EA);
  static const secondaryText  = Color(0xFF8E8E93);
  static const tertiaryText   = Color(0xFFC7C7CC);

  // Dark mode
  static const darkBackground     = Color(0xFF000000);
  static const darkSurface        = Color(0xFF1C1C1E);
  static const darkSurfaceVariant = Color(0xFF2C2C2E);
  static const darkDivider        = Color(0xFF38383A);
  static const darkPrimary        = Color(0xFFFFFFFF);
  static const darkSecondaryText  = Color(0xFF8E8E93);
}
```

### Typography

Use `google_fonts` for `Inter`. Full `TextTheme`:

```
displayLarge:   Inter 34sp w700 letterSpacing:-0.5   // Cash on Hand hero
displayMedium:  Inter 28sp w700 letterSpacing:-0.3
headlineLarge:  Inter 22sp w600 letterSpacing:-0.2
headlineMedium: Inter 18sp w600
titleLarge:     Inter 17sp w600
titleMedium:    Inter 15sp w500
bodyLarge:      Inter 17sp w400
bodyMedium:     Inter 15sp w400
labelLarge:     Inter 15sp w600                       // Buttons
labelMedium:    Inter 13sp w500
labelSmall:     Inter 11sp w500 letterSpacing:0.5    // Section eyebrows (UPPERCASE)
```

### GlassCard Component

```dart
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final double borderRadius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius ?? 20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding ?? const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: color ?? Theme.of(context).colorScheme.surface.withOpacity(0.85),
            borderRadius: BorderRadius.circular(borderRadius ?? 20),
            border: Border.all(color: Colors.white.withOpacity(0.5), width: 1),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 20, offset: Offset(0, 4))],
          ),
          child: child,
        ),
      ),
    );
  }
}
```

---

## DATA MODELS

All models use Hive `@HiveType` annotations. Run `build_runner` after defining all models.

### SplitItem (embedded, typeId: 5)

```dart
@HiveType(typeId: 5)
class SplitItem {
  @HiveField(0) late String categoryId;
  @HiveField(1) late double amount;      // Always positive
  @HiveField(2) String? note;            // Optional per-split note
}
```

### Transaction (typeId: 0)

```dart
@HiveType(typeId: 0)
class Transaction extends HiveObject {
  @HiveField(0)  late String id;              // UUID v4
  @HiveField(1)  late double amount;          // Always positive; = sum of splitItems if isSplit
  @HiveField(2)  late String type;            // 'income' | 'expense'
  @HiveField(3)  late String categoryId;      // Empty string '' if isSplit = true
  @HiveField(4)  late DateTime date;
  @HiveField(5)  String? note;
  @HiveField(6)  late DateTime createdAt;
  @HiveField(7)  bool isSplit = false;
  @HiveField(8)  List<SplitItem> splitItems = []; // Non-empty only when isSplit = true
  @HiveField(9)  String? receiptImagePath;    // Absolute file path, nullable
}
```

**Calculation rule for split transactions**: When computing spending by category, iterate `splitItems` instead of using `categoryId`. The parent `amount` is always the exact sum of `splitItems` amounts — enforce this at save time.

### Budget (typeId: 1)

```dart
@HiveType(typeId: 1)
class Budget extends HiveObject {
  @HiveField(0) late String id;
  @HiveField(1) late String categoryId;
  @HiveField(2) late double limitAmount;     // Base user-set limit (never includes rollover)
  @HiveField(3) late int month;              // 1–12
  @HiveField(4) late int year;
  @HiveField(5) bool isRollover = false;     // If true, unused previous month budget rolls forward
  // 'spent' is NEVER stored — always computed at runtime
}
```

### Category (typeId: 2)

```dart
@HiveType(typeId: 2)
class Category extends HiveObject {
  @HiveField(0) late String id;
  @HiveField(1) late String name;
  @HiveField(2) late String emoji;
  @HiveField(3) late String colorHex;
  @HiveField(4) late String type;            // 'expense' | 'income' | 'both'
  @HiveField(5) bool isSystem = true;
  @HiveField(6) bool isArchived = false;
}
```

**Seed system categories on first launch** (only if categories box is empty):

| Name | Emoji | Color | Type |
|---|---|---|---|
| Food & Dining | 🍔 | #FF6B6B | expense |
| Transportation | 🚗 | #4ECDC4 | expense |
| Shopping | 🛍️ | #45B7D1 | expense |
| Entertainment | 🎬 | #96CEB4 | expense |
| Health | 💊 | #FFEAA7 | expense |
| Utilities | 💡 | #DDA0DD | expense |
| Rent / EMI | 🏠 | #98D8C8 | expense |
| Education | 📚 | #F7DC6F | expense |
| Travel | ✈️ | #BB8FCE | expense |
| Personal Care | 💆 | #F1948A | expense |
| Subscriptions | 📱 | #85C1E9 | expense |
| Gifts | 🎁 | #F0B27A | expense |
| Miscellaneous | 📦 | #AEB6BF | expense |
| Cash Received | 💵 | #2ECC71 | income |

### Preset (typeId: 3)

```dart
@HiveType(typeId: 3)
class Preset extends HiveObject {
  @HiveField(0) late String id;
  @HiveField(1) late String label;           // e.g. "Auto Fare", "Lunch"
  @HiveField(2) late double amount;          // Default amount (user can edit before saving)
  @HiveField(3) late String type;            // 'income' | 'expense'
  @HiveField(4) late String categoryId;      // Must reference a valid Category
  @HiveField(5) String? note;                // Default note (editable before saving)
  @HiveField(6) late int sortOrder;          // User-defined sort order for display
  @HiveField(7) late DateTime createdAt;
}
```

### PlannedExpense (typeId: 4)

```dart
@HiveType(typeId: 4)
class PlannedExpense extends HiveObject {
  @HiveField(0) late String id;
  @HiveField(1) late String label;           // e.g. "College fee", "Amazon order"
  @HiveField(2) late double amount;
  @HiveField(3) late String categoryId;
  @HiveField(4) late DateTime dueDate;
  @HiveField(5) String? note;
  @HiveField(6) bool isCompleted = false;    // User marks done; it disappears from upcoming
  @HiveField(7) late DateTime createdAt;
}
```

### MonthlyReview (typeId: 6)

```dart
@HiveType(typeId: 6)
class MonthlyReview extends HiveObject {
  @HiveField(0) late String id;
  @HiveField(1) late int month;
  @HiveField(2) late int year;
  @HiveField(3) String? notes;               // Free-text reflection, nullable
  @HiveField(4) late DateTime createdAt;
  @HiveField(5) late DateTime updatedAt;
  // All financial figures (income, expenses, etc.) are computed at view time from transactions.
  // Nothing financial is stored in this model.
}
```

### UserPreferences (Hive box 'prefs', string keys)

```dart
const keyUserName          = 'userName';          // String
const keyOnboardingDone    = 'onboardingDone';    // bool
const keyDarkMode          = 'darkMode';           // String: 'light' | 'dark' | 'system'
const keyWeekStartsMonday  = 'weekStartsMonday';  // bool, default false
const keyAppLockEnabled    = 'appLockEnabled';    // bool, default false
```

---

## CALCULATION ENGINE

**Single source of truth. No widget, provider, or screen may perform arithmetic on monetary values outside this file.**

```dart
// core/utils/finance_calculator.dart
// Pure Dart — zero Flutter imports.

class FinanceCalculator {

  // ═══════════════════════════════════════════════════
  // BALANCE
  // ═══════════════════════════════════════════════════

  /// All-time cash on hand = Σ income − Σ expenses.
  /// Split transactions contribute via their splitItems, not their categoryId.
  static double computeCashOnHand(List<Transaction> transactions) {
    double balance = 0;
    for (final t in transactions) {
      if (t.type == 'income')  balance += t.amount;
      if (t.type == 'expense') balance -= t.amount;
    }
    return balance;
  }

  // ═══════════════════════════════════════════════════
  // MONTHLY
  // ═══════════════════════════════════════════════════

  static double computeMonthlyIncome(List<Transaction> txns, int month, int year) =>
    txns.where((t) => t.type == 'income' && t.date.month == month && t.date.year == year)
        .fold(0.0, (s, t) => s + t.amount);

  static double computeMonthlyExpenses(List<Transaction> txns, int month, int year) =>
    txns.where((t) => t.type == 'expense' && t.date.month == month && t.date.year == year)
        .fold(0.0, (s, t) => s + t.amount);

  static double computeMonthlyNet(List<Transaction> txns, int month, int year) =>
    computeMonthlyIncome(txns, month, year) - computeMonthlyExpenses(txns, month, year);

  /// Returns 0 (not null) when income is 0. Callers display "—" when income = 0.
  static double computeMonthlySavingsRate(List<Transaction> txns, int month, int year) {
    final income = computeMonthlyIncome(txns, month, year);
    if (income == 0) return 0;
    return (computeMonthlyNet(txns, month, year) / income) * 100;
  }

  // ═══════════════════════════════════════════════════
  // CATEGORY SPENDING
  // ═══════════════════════════════════════════════════

  /// Returns Map<categoryId, totalSpent> for a given month/year.
  /// Split transactions: contribute each SplitItem to its respective categoryId.
  /// Non-split expense transactions: contribute to their categoryId as normal.
  static Map<String, double> computeSpendingByCategory(
    List<Transaction> txns, int month, int year,
  ) {
    final result = <String, double>{};
    for (final t in txns) {
      if (t.type != 'expense') continue;
      if (t.date.month != month || t.date.year != year) continue;

      if (t.isSplit) {
        for (final item in t.splitItems) {
          result[item.categoryId] = (result[item.categoryId] ?? 0) + item.amount;
        }
      } else {
        result[t.categoryId] = (result[t.categoryId] ?? 0) + t.amount;
      }
    }
    return result;
  }

  /// All-time spending by category (for analytics totals).
  static Map<String, double> computeAllTimeSpendingByCategory(List<Transaction> txns) {
    final result = <String, double>{};
    for (final t in txns.where((t) => t.type == 'expense')) {
      if (t.isSplit) {
        for (final item in t.splitItems) {
          result[item.categoryId] = (result[item.categoryId] ?? 0) + item.amount;
        }
      } else {
        result[t.categoryId] = (result[t.categoryId] ?? 0) + t.amount;
      }
    }
    return result;
  }

  // ═══════════════════════════════════════════════════
  // BUDGETS
  // ═══════════════════════════════════════════════════

  static double computeBudgetUtilization(double spent, double effectiveLimit) {
    if (effectiveLimit <= 0) return 0;
    return (spent / effectiveLimit) * 100;
  }

  static String budgetStatusLabel(double utilizationPercent) {
    if (utilizationPercent >= 100) return 'Over Budget';
    if (utilizationPercent >= 70)  return 'Warning';
    return 'On Track';
  }

  /// Effective budget limit for a category in a given month.
  /// If isRollover = true: effectiveLimit = limit + max(0, prevMonthLimit − prevMonthSpent).
  /// If isRollover = false: effectiveLimit = limit.
  /// prevMonthLimit: the limitAmount of the Budget record for the previous month (0 if no budget set).
  /// Never rolls over a negative balance (overspend does NOT reduce next month's limit).
  static double computeEffectiveBudgetLimit({
    required double baseLimit,
    required bool isRollover,
    required double prevMonthLimit,
    required double prevMonthSpent,
  }) {
    if (!isRollover) return baseLimit;
    final rolloverAmount = (prevMonthLimit - prevMonthSpent).clamp(0.0, double.infinity);
    return baseLimit + rolloverAmount;
  }

  // ═══════════════════════════════════════════════════
  // DAILY AVERAGE
  // ═══════════════════════════════════════════════════

  /// Uses actual days in the given month as divisor.
  static double computeDailyAverage(List<Transaction> txns, int month, int year) {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    return computeMonthlyExpenses(txns, month, year) / daysInMonth;
  }

  // ═══════════════════════════════════════════════════
  // FORECAST
  // ═══════════════════════════════════════════════════

  /// Linear spending forecast for the current month.
  /// Method: dailyAverage (spend so far / days elapsed) × total days in month.
  /// Returns null if no days have elapsed (first day of month with no transactions).
  static double? computeMonthlySpendingForecast(List<Transaction> txns, DateTime now) {
    final daysElapsed = now.day; // day-of-month is 1-indexed; use as elapsed days count
    if (daysElapsed == 0) return null;
    final spentSoFar = computeMonthlyExpenses(txns, now.month, now.year);
    if (spentSoFar == 0) return 0;
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final dailyRate = spentSoFar / daysElapsed;
    return dailyRate * daysInMonth;
  }

  // ═══════════════════════════════════════════════════
  // WEEKLY BREAKDOWN
  // ═══════════════════════════════════════════════════

  /// Splits a month into ISO weeks (Mon–Sun by default, or Sun–Sat per preference).
  /// Returns List of WeeklyDataPoint, each with startDate, endDate, totalExpense, totalIncome.
  static List<WeeklyDataPoint> computeWeeklyBreakdown(
    List<Transaction> txns,
    int month,
    int year, {
    bool weekStartsMonday = true,
  }) {
    final firstDay = DateTime(year, month, 1);
    final lastDay  = DateTime(year, month + 1, 0);
    final startWeekday = weekStartsMonday ? DateTime.monday : DateTime.sunday;

    final weeks = <WeeklyDataPoint>[];
    DateTime weekStart = firstDay;

    while (weekStart.isBefore(lastDay) || weekStart.isAtSameMomentAs(lastDay)) {
      // Find the end of this week (6 days after weekStart, capped to lastDay)
      DateTime weekEnd = weekStart.add(const Duration(days: 6));
      if (weekEnd.isAfter(lastDay)) weekEnd = lastDay;

      final weekTxns = txns.where((t) =>
        !t.date.isBefore(weekStart) && !t.date.isAfter(weekEnd));

      weeks.add(WeeklyDataPoint(
        weekStart: weekStart,
        weekEnd:   weekEnd,
        totalExpense: weekTxns.where((t) => t.type == 'expense').fold(0.0, (s, t) => s + t.amount),
        totalIncome:  weekTxns.where((t) => t.type == 'income').fold(0.0, (s, t) => s + t.amount),
      ));

      weekStart = weekEnd.add(const Duration(days: 1));
    }
    return weeks;
  }

  // ═══════════════════════════════════════════════════
  // YEAR-TO-DATE
  // ═══════════════════════════════════════════════════

  static YearToDate computeYearToDate(List<Transaction> txns, int year) {
    final ytdTxns = txns.where((t) => t.date.year == year);
    final income   = ytdTxns.where((t) => t.type == 'income').fold(0.0, (s, t) => s + t.amount);
    final expenses = ytdTxns.where((t) => t.type == 'expense').fold(0.0, (s, t) => s + t.amount);
    return YearToDate(
      year: year,
      totalIncome: income,
      totalExpenses: expenses,
      totalSaved: income - expenses,
      savingsRate: income > 0 ? ((income - expenses) / income) * 100 : 0,
    );
  }

  // ═══════════════════════════════════════════════════
  // SMART INSIGHTS
  // ═══════════════════════════════════════════════════

  /// Generates a list of plain-text insight strings derived from transaction data.
  /// All strings are factual — no motivational filler. Max 5 insights returned.
  /// Returns empty list if insufficient data (< 2 months of transactions).
  static List<SmartInsight> generateInsights(
    List<Transaction> txns,
    List<Budget> budgets,
    List<Category> categories,
    DateTime now,
  ) {
    final insights = <SmartInsight>[];
    final thisMonth = now.month;
    final thisYear  = now.year;
    final prevMonth = DateTime(thisYear, thisMonth - 1);

    final thisSpend = computeMonthlyExpenses(txns, thisMonth, thisYear);
    final prevSpend = computeMonthlyExpenses(txns, prevMonth.month, prevMonth.year);

    // Insight 1: Month-over-month total spending change
    if (prevSpend > 0 && thisSpend > 0) {
      final pct = ((thisSpend - prevSpend) / prevSpend) * 100;
      final dir = pct > 0 ? 'up' : 'down';
      final absPct = pct.abs().toStringAsFixed(0);
      insights.add(SmartInsight(
        icon: pct > 0 ? '📈' : '📉',
        type: pct > 0 ? InsightType.warning : InsightType.positive,
        text: 'Total spending is $dir ${absPct}% vs last month.',
      ));
    }

    // Insight 2: Biggest category delta vs last month
    final thisCategory = computeSpendingByCategory(txns, thisMonth, thisYear);
    final prevCategory = computeSpendingByCategory(txns, prevMonth.month, prevMonth.year);
    String? biggestDeltaCatId;
    double biggestDelta = 0;
    for (final catId in thisCategory.keys) {
      final delta = (thisCategory[catId] ?? 0) - (prevCategory[catId] ?? 0);
      if (delta.abs() > biggestDelta.abs()) {
        biggestDelta = delta;
        biggestDeltaCatId = catId;
      }
    }
    if (biggestDeltaCatId != null && biggestDelta.abs() > 100) {
      final cat = categories.firstWhere((c) => c.id == biggestDeltaCatId, orElse: () => _unknownCategory());
      final dir = biggestDelta > 0 ? 'up' : 'down';
      insights.add(SmartInsight(
        icon: cat.emoji,
        type: biggestDelta > 0 ? InsightType.warning : InsightType.positive,
        text: '${cat.name} spending is $dir ₹${biggestDelta.abs().toStringAsFixed(0)} vs last month.',
      ));
    }

    // Insight 3: Budget performance — how many categories are on track
    final currentBudgets = budgets.where((b) => b.month == thisMonth && b.year == thisYear).toList();
    if (currentBudgets.isNotEmpty) {
      final onTrack = currentBudgets.where((b) {
        final spent = thisCategory[b.categoryId] ?? 0;
        return computeBudgetUtilization(spent, b.limitAmount) < 70;
      }).length;
      insights.add(SmartInsight(
        icon: '✅',
        type: InsightType.neutral,
        text: '$onTrack of ${currentBudgets.length} budget categories on track this month.',
      ));
    }

    // Insight 4: Highest-spend day of week (current month)
    final dayTotals = List<double>.filled(7, 0); // index 0 = Monday
    for (final t in txns.where((t) => t.type == 'expense' && t.date.month == thisMonth && t.date.year == thisYear)) {
      final dayIndex = (t.date.weekday - 1) % 7; // weekday: 1=Mon → index 0
      dayTotals[dayIndex] += t.amount;
    }
    final maxDay = dayTotals.reduce((a, b) => a > b ? a : b);
    if (maxDay > 0) {
      const dayNames = ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
      final maxDayIndex = dayTotals.indexOf(maxDay);
      insights.add(SmartInsight(
        icon: '📅',
        type: InsightType.neutral,
        text: 'You spend most on ${dayNames[maxDayIndex]}s this month.',
      ));
    }

    // Insight 5: Spending pace vs last month
    final forecast = computeMonthlySpendingForecast(txns, now);
    if (forecast != null && prevSpend > 0) {
      final diff = forecast - prevSpend;
      if (diff.abs() > 500) {
        final dir = diff > 0 ? 'more' : 'less';
        insights.add(SmartInsight(
          icon: '🔮',
          type: diff > 0 ? InsightType.warning : InsightType.positive,
          text: 'At this pace you\'ll spend ₹${diff.abs().toStringAsFixed(0)} $dir than last month.',
        ));
      }
    }

    return insights.take(5).toList();
  }

  // ═══════════════════════════════════════════════════
  // 50/30/20 RULE
  // ═══════════════════════════════════════════════════

  /// Given a monthly income, returns suggested limits under the 50/30/20 rule.
  /// 50% = needs, 30% = wants, 20% = savings.
  /// Returns a plain suggestion string + breakdowns. Caller maps to categories.
  static BudgetSuggestion computeFiftyThirtyTwenty(double monthlyIncome) {
    return BudgetSuggestion(
      income:   monthlyIncome,
      needs:    monthlyIncome * 0.50,    // Rent, food, utilities, transport, health
      wants:    monthlyIncome * 0.30,    // Entertainment, shopping, subscriptions
      savings:  monthlyIncome * 0.20,    // Do not spend / keep as cash
    );
  }

  // ═══════════════════════════════════════════════════
  // TRENDS
  // ═══════════════════════════════════════════════════

  static List<MonthlyDataPoint> computeMonthlyExpenseTrend(
    List<Transaction> txns, DateTime ref, int numMonths,
  ) => List.generate(numMonths, (i) {
    final d = DateTime(ref.year, ref.month - (numMonths - 1 - i));
    return MonthlyDataPoint(month: d.month, year: d.year,
        amount: computeMonthlyExpenses(txns, d.month, d.year));
  });

  static List<MonthlyDataPoint> computeMonthlyIncomeTrend(
    List<Transaction> txns, DateTime ref, int numMonths,
  ) => List.generate(numMonths, (i) {
    final d = DateTime(ref.year, ref.month - (numMonths - 1 - i));
    return MonthlyDataPoint(month: d.month, year: d.year,
        amount: computeMonthlyIncome(txns, d.month, d.year));
  });

  // ═══════════════════════════════════════════════════
  // MONTH COMPARISON
  // ═══════════════════════════════════════════════════

  static MonthComparison compareMonths(
    List<Transaction> txns,
    int monthA, int yearA,
    int monthB, int yearB,
  ) {
    final incA  = computeMonthlyIncome(txns, monthA, yearA);
    final incB  = computeMonthlyIncome(txns, monthB, yearB);
    final expA  = computeMonthlyExpenses(txns, monthA, yearA);
    final expB  = computeMonthlyExpenses(txns, monthB, yearB);
    final savA  = computeMonthlyNet(txns, monthA, yearA);
    final savB  = computeMonthlyNet(txns, monthB, yearB);
    return MonthComparison(
      incomeA: incA, incomeB: incB,
      expenseA: expA, expenseB: expB,
      savingsA: savA, savingsB: savB,
      savingsRateA: computeMonthlySavingsRate(txns, monthA, yearA),
      savingsRateB: computeMonthlySavingsRate(txns, monthB, yearB),
      incomeDelta: incB - incA,
      expenseDelta: expB - expA,
      savingsDelta: savB - savA,
    );
  }

  static Category _unknownCategory() => Category()
    ..id = '' ..name = 'Unknown' ..emoji = '📦' ..colorHex = '#AEB6BF' ..type = 'expense';
}

// ───────────────────────────────────────────────────────
// DATA CLASSES (no Hive, plain Dart)
// ───────────────────────────────────────────────────────

class MonthlyDataPoint {
  final int month, year;
  final double amount;
  const MonthlyDataPoint({required this.month, required this.year, required this.amount});
}

class WeeklyDataPoint {
  final DateTime weekStart, weekEnd;
  final double totalExpense, totalIncome;
  const WeeklyDataPoint({required this.weekStart, required this.weekEnd,
      required this.totalExpense, required this.totalIncome});
  String get label => '${weekStart.day}/${weekStart.month}';
}

class YearToDate {
  final int year;
  final double totalIncome, totalExpenses, totalSaved, savingsRate;
  const YearToDate({required this.year, required this.totalIncome,
      required this.totalExpenses, required this.totalSaved, required this.savingsRate});
}

class MonthComparison {
  final double incomeA, incomeB, expenseA, expenseB;
  final double savingsA, savingsB, savingsRateA, savingsRateB;
  final double incomeDelta, expenseDelta, savingsDelta;
  const MonthComparison({
    required this.incomeA, required this.incomeB,
    required this.expenseA, required this.expenseB,
    required this.savingsA, required this.savingsB,
    required this.savingsRateA, required this.savingsRateB,
    required this.incomeDelta, required this.expenseDelta, required this.savingsDelta,
  });
}

class BudgetSuggestion {
  final double income, needs, wants, savings;
  const BudgetSuggestion({required this.income, required this.needs,
      required this.wants, required this.savings});
}

enum InsightType { positive, warning, neutral }

class SmartInsight {
  final String icon;
  final InsightType type;
  final String text;
  const SmartInsight({required this.icon, required this.type, required this.text});
}

class MonthSummary {
  final double income, expenses, net, savingsRate;
  const MonthSummary({required this.income, required this.expenses,
      required this.net, required this.savingsRate});
}

class BudgetStatus {
  final Budget budget;
  final Category category;
  final double spent, utilization, effectiveLimit;
  final String statusLabel;
  const BudgetStatus({required this.budget, required this.category,
      required this.spent, required this.utilization,
      required this.effectiveLimit, required this.statusLabel});
}
```

---

## CURRENCY FORMATTER

```dart
class CurrencyFormatter {
  static final _full      = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
  static final _noDecimal = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  static String format(double amount)      => _full.format(amount);
  static String formatRound(double amount) => _noDecimal.format(amount);

  static String formatCompact(double amount) {
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (abs >= 10000000) return '${sign}₹${(abs / 10000000).toStringAsFixed(1)}Cr';
    if (abs >= 100000)   return '${sign}₹${(abs / 100000).toStringAsFixed(1)}L';
    if (abs >= 1000)     return '${sign}₹${(abs / 1000).toStringAsFixed(1)}K';
    return '${sign}₹${abs.toStringAsFixed(0)}';
  }

  static String formatDelta(double amount) {
    final sign = amount >= 0 ? '+' : '';
    return '$sign${_full.format(amount)}';
  }
}
```

---

## APP LOCK (NATIVE ANDROID)

Use `local_auth` which invokes Android's native `BiometricPrompt` with device credential fallback enabled. This means the user's existing phone lock — fingerprint, face unlock, PIN, pattern, or password — is used directly. The app never manages its own PIN.

```dart
// core/services/auth_service.dart
import 'package:local_auth/local_auth.dart';

class AuthService {
  static final _auth = LocalAuthentication();

  /// Returns true if authentication succeeded, false if failed or cancelled.
  static Future<bool> authenticate() async {
    try {
      final canAuth = await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
      if (!canAuth) return true; // Device has no lock — let through

      return await _auth.authenticate(
        localizedReason: 'Unlock your budget app',
        options: const AuthenticationOptions(
          biometricOnly: false,  // CRITICAL: allows PIN/pattern fallback
          stickyAuth: true,      // Persist auth prompt if app goes to background
        ),
      );
    } catch (_) {
      return false;
    }
  }
}
```

**Lock behavior:**
- Controlled by `appLockEnabled` preference (default: false)
- When enabled: on every `AppLifecycleState.resumed` event (app comes to foreground), show a full-screen lock overlay and call `AuthService.authenticate()`
- If authentication succeeds: remove overlay, show app
- If authentication fails or is cancelled: keep overlay shown, show "Try Again" button
- The lock overlay is a simple dark/blur screen with the app name and a lock icon — no financial data visible
- Implement via a `WidgetsBindingObserver` in the root `BudgetApp` widget using a `ValueNotifier<bool> isLocked`
- On first launch (onboarding): lock is disabled by default, user enables it in Settings

---

## ONBOARDING FLOW

Runs once. `onboardingDone = true` persisted on completion. Never shown again.

### Screen 1: Welcome
- Full-screen with app name + tagline: "Every rupee, accounted for."
- Subtle animated background gradient
- "Get Started →" CTA

### Screen 2: Your Name
- "What should we call you?" prompt
- Auto-focused text field, keyboard shown immediately
- Validation: non-empty after trim
- Stored as `userName`

### Screen 3: Set Monthly Budgets *(optional)*
- Heading: "Set monthly limits"
- Subheading: "You can skip this and set budgets later."
- Scrollable list of expense categories with ₹ amount fields
- Live total: "Monthly budget total: ₹X"
- Buttons: "Skip" | "Save & Continue"

### Screen 4: All Set!
- "You're all set, {userName}!" 
- Confetti animation (`confetti` package)
- "Start Tracking →" → sets `onboardingDone = true`, navigates to `/home/dashboard` replacing stack

---

## NAVIGATION

```
GoRouter:
  /onboarding                   → OnboardingFlow
  /home  (ShellRoute)           → AppShell (bottom nav)
    /home/dashboard
    /home/transactions
    /home/transactions/:id      → TransactionDetail
    /home/analytics
    /home/budgets
    /home/settings
    /home/settings/categories   → CategoryManager
    /home/settings/presets      → PresetManager
    /home/planned               → PlannedExpenses (accessible from dashboard)
    /home/review/:month/:year   → MonthlyReview
```

**Bottom nav (5 tabs):** Dashboard | Transactions | Analytics | Budgets | Settings

Guard: `onboardingDone == false` → redirect to `/onboarding` regardless of requested route.

---

## SCREENS & FEATURES

### 1. DASHBOARD

**Lock overlay** (rendered above everything when `isLocked == true`):
- Blurred/dark overlay, app icon, "Tap to unlock" text
- On tap → `AuthService.authenticate()`

**Header** (not a card)
- "Good morning/afternoon/evening, {userName}"
- Date: "Saturday, 14 June 2025"

**Cash on Hand Card** (GlassCard, hero)
- Label: "CASH ON HAND"
- Value: `computeCashOnHand(...)` — animated counter, large `displayLarge`
- Color: green if ≥ 0, red if < 0
- If negative: small warning chip "Spending exceeds income logged"

**This Month Row** (2 side-by-side cards)
- In: monthly income (green)
- Out: monthly expenses (red)

**Spending Forecast Card** (only shown if current month has ≥ 3 days of data)
- Label: "FORECAST FOR {MONTH}"
- Value: `computeMonthlySpendingForecast(...)`
- Subtext: "Projected vs ₹{lastMonthExpenses} last month"
- Color: red if forecast > last month, green if less

**Monthly Net Card**
- Net = income − expenses, colored by sign
- Savings rate: "Saved X% of income" OR "—" if no income logged

**Smart Insights Carousel**
- Horizontal scroll of `SmartInsight` cards (up to 5)
- Each card: large emoji, insight text, subtle color by type (green/orange/grey background)
- Only shown if `generateInsights(...)` returns at least 1 item
- Label above: "INSIGHTS"

**Quick-Add Presets Row**
- Label: "QUICK ADD"
- Horizontal scroll of preset chips
- Each chip: emoji + label + ₹amount
- Tapping a preset opens the Add Transaction sheet **pre-filled** with the preset's values (amount, category, note) — user can still edit every field before saving
- "Manage →" link → `/home/settings/presets`
- Empty state: "No presets yet — add some in Settings"

**Budget Snapshot** (horizontal scroll of budget cards)
- One card per active budget for current month
- Progress bar, ₹ spent of ₹ effective limit (shows rollover if applicable)
- Status chip

**Upcoming Planned Expenses**
- Next 3 planned expenses sorted by due date
- Each row: label, ₹amount, due date, category emoji
- "See all →" → `/home/planned`
- If none: don't render this section

**Recent Transactions** (last 5)
- Each row: emoji badge, note/category, amount, relative date
- "See all →" → Transactions tab

**FAB** (bottom right)
- Main button tapped → two sub-buttons slide up:
  - "💵 Add Cash" (green)
  - "💸 Add Expense" (red)
- Spring animation, background dims

---

### 2. TRANSACTIONS

**Search + Filters**
- Real-time search on note text
- Filter chips: All | Income | Expenses
- Filter sheet: date range, category multi-select, amount range min/max

**Grouped List** (by date, newest first)
- Section header: "TODAY — ₹X" / "YESTERDAY" / "MON, 14 JUN"
- Each row:
  - Split transactions: show 🔀 split icon badge on emoji
  - Receipt icon if `receiptImagePath != null`
  - Amount colored by type
- Swipe left → Delete (confirmation)
- Tap → Transaction Detail

**Transaction Detail Screen**
- Shows: type, amount, category (or split breakdown), date/time, note, receipt photo (tappable thumbnail → full-screen view)
- Edit button → opens pre-filled Add/Edit sheet
- Delete button with confirmation
- For split transactions: shows itemized list of split items with category + amount each

**Add Income Bottom Sheet**
- Title: "Add Cash Received"
- Fields: Amount (auto-focused), Date (defaults today), Note (optional)
- Category locked to "Cash Received"
- Submit: "Add Cash ✓" (green)

**Add Expense Bottom Sheet**
- Title: "Add Expense"
- Fields: Amount, Category (grid picker, required), Date, Note (optional)
- "Split this expense" toggle:
  - When ON: amount field becomes read-only (auto-summed from splits)
  - Split items section appears: list of rows, each with Category picker + Amount field
  - "Add split item +" button (minimum 2 items required when split is on)
  - Running total shown: "₹X of ₹Y allocated" — submit blocked until all amounts sum exactly to the entered total
  - Validation: sum of split items must equal the total amount exactly (to the paisa)
- Receipt photo: "📷 Add Receipt" button → `image_picker` → stores file path on transaction
- Submit: "Add Expense ✓" (red)
- Validation for split: sum of all `splitItems.amount` must equal `transaction.amount`. Show inline error if mismatch.

**Both sheets**: success snackbar "₹X added" with Undo (3s). Undo deletes the transaction. `HapticFeedback.mediumImpact()` on successful save.

---

### 3. ANALYTICS

**Period Selector** — sticky: 3M | 6M | 12M

**Section A: Income & Expense Trends**
- Line chart: income (blue) vs expenses (red) over selected period, fill gradients, touch tooltip

**Section B: Monthly Net (Savings) Bar Chart**
- Green = positive, red = negative, value labels on bars

**Section C: Spending Breakdown (Current Month)**
- Donut chart by category (split-aware: uses splitItems)
- Tap segment → center shows category + amount + %
- Top 5 categories ranked list with bar indicators

**Section D: Weekly Breakdown**
- Bar chart: current month split into weeks (W1, W2, W3, W4, partial W5)
- Two bars per week: expenses (red) + income (green)
- Data from `computeWeeklyBreakdown(...)`
- Below chart: "Highest spend week: W{n} — ₹X"

**Section E: Year-to-Date Summary**
- Card showing current year totals from `computeYearToDate(...)`
- Income YTD, Expenses YTD, Saved YTD, Savings Rate YTD
- Monthly net bar chart for Jan–current month (all 12 months of year shown, future months = ₹0 bar)

**Section F: Month Comparison**
- Two month dropdowns (default: current vs previous)
- Grouped bar chart per category
- Comparison table: Income | Expenses | Saved | Savings Rate with delta column

**Section G: Daily Heatmap**
- Calendar grid for selected month
- Color intensity by daily spend
- Tap day → bottom sheet of that day's transactions

**Section H: Day-of-Week Analysis**
- Bar chart: average spend by day of week
- Highest day highlighted

**Section I: Category Trend**
- Select any category → line chart of monthly spending over 12 months

---

### 4. BUDGETS

**Header**: Month/year with ← → navigation

**50/30/20 Suggestion Banner** (shown when at least one month of income is logged)
- Based on average of last 3 months income logged: `computeMonthlyIncome(...)` for each
- Shows: "Based on ₹X avg income: Needs ₹Y · Wants ₹Z · Savings ₹W"
- "Apply as budgets" button → pre-fills the category budget amounts proportionally by type
  - Needs categories: Rent/EMI, Food, Transport, Health, Utilities (50% split equally among these)
  - Wants categories: Entertainment, Shopping, Subscriptions, Personal Care, Gifts (30% split equally)
  - User reviews pre-filled amounts and can edit before saving

**Summary Row**: Total budgeted | Total spent | Remaining

**Budget Cards** with rollover support:
- Shows: "₹{effectiveLimit} limit" (if rollover, shows "₹{base} + ₹{rollover} rollover")
- Progress bar against effective limit
- Status chip

**Rollover toggle** on each budget card (long-press → edit sheet with rollover toggle)

**Copy Last Month's Budgets** button (top right of Budgets screen)
- Copies all Budget records from previous month into current month
- Only copies categories not already budgeted in current month
- Shows confirmation: "Copied {n} budgets from {month}. Tap to review."
- Does NOT copy rollover amounts — those are computed fresh

**Add Budget FAB**:
- Category picker (only categories without a current-month budget)
- Amount field
- Rollover toggle with explanation tooltip: "Unused budget carries forward to next month"

---

### 5. PLANNED EXPENSES (`/home/planned`)

**Upcoming list** (sorted by due date ascending)
- Each card: label, ₹amount, category emoji, due date, days remaining chip
- Due today: highlighted in orange
- Overdue (past due, not completed): highlighted in red with "Overdue" chip
- "Mark as Done ✓" button → sets `isCompleted = true`, removes from list
- Swipe left → delete
- Tap → edit sheet

**Completed list** (collapsible section at bottom)
- Shows completed planned expenses for the current month

**Add Planned Expense FAB**:
- Label, amount, category, due date, note (optional)

**Dashboard integration**: "Upcoming" section shows next 3, sorted by due date

---

### 6. MONTHLY REVIEW (`/home/review/:month/:year`)

Accessible from: a "Review" button in the Budgets header for past months, or a "Monthly Review" option in Settings.

**Auto-generated summary section** (computed, not stored):
- Month name + year heading
- Total income, total expenses, net, savings rate
- Biggest spending category
- Budget performance: "X of Y categories stayed within budget"
- Best category: "Most under budget: {category} — ₹X saved vs limit"
- Worst category (if any over budget): "{category} — ₹X over limit"

**Free-text notes section**:
- Large multi-line `TextField`: "Add your reflection for this month…"
- Auto-saves on every keystroke (debounced 800ms) to `MonthlyReview` Hive record
- Previously saved notes are loaded on open

**PDF Export button** (top right):
- Calls `PdfService.generateMonthlyReport(month, year, transactions, budgets, categories)`
- Opens native Android share sheet with the PDF

---

### 7. PRESETS MANAGER (`/home/settings/presets`)

**List of all presets**, sorted by `sortOrder`
- Each row: emoji (from category) + label + ₹amount + category name
- Drag handle on right for reordering (updates `sortOrder`)
- Swipe left → delete
- Tap → edit sheet

**Add Preset FAB**:
Bottom sheet:
- Label (required): short name e.g. "Auto fare", "Lunch at canteen"
- Amount (required): default amount (editable when used)
- Type: Expense / Income (segmented)
- Category (required): picker filtered by selected type
- Note (optional): default note

**Edit Preset**:
Same sheet, pre-filled, with a "Delete" option at bottom

**Usage**: Tapping a preset on the Dashboard opens the standard Add sheet with all fields pre-filled from the preset. The user can change any field (amount, category, date, note) before saving. **The preset itself is never modified by use** — it is only a template.

---

### 8. SETTINGS

**Profile**: Name (editable)

**Security**
- "App Lock" toggle
  - When turned ON: immediately calls `AuthService.authenticate()` to confirm before enabling
  - If auth fails: toggle reverts to OFF
  - When ON: lock screen shown on every app resume
  - Uses device's existing PIN/biometric — no setup required in-app

**Appearance**
- Theme: Light | Dark | System
- Week starts on: Sunday | Monday

**Budgets**
- Link to: 50/30/20 suggestion (also accessible from Budgets tab)

**Quick-Add Presets** → `/home/settings/presets`

**Data Management**
- Export to CSV: Date, Type, Category, Amount (₹), Note — saved via `share_plus`
- Export Monthly Report (PDF) → opens month picker → generates PDF via `PdfService`
- Clear All Data: requires typing "DELETE MY DATA" in dialog to confirm

**Categories** → `/home/settings/categories`

**Category Manager**
- All categories listed (system + custom)
- System: edit emoji + color only
- Custom: full edit + archive
- Add Category FAB: name, emoji (text input for any emoji), color picker (16 preset colors), type

**About**: app version (`package_info_plus`), "Built for personal use 🇮🇳"

---

## PDF SERVICE

```dart
// core/services/pdf_service.dart
// Uses 'pdf' package. No network calls — fully local.

class PdfService {
  static Future<File> generateMonthlyReport({
    required int month,
    required int year,
    required List<Transaction> transactions,
    required List<Budget> budgets,
    required List<Category> categories,
  }) async {
    final pdf = pw.Document();
    final monthName = DateFormat('MMMM yyyy').format(DateTime(year, month));

    // Compute all values using FinanceCalculator — no inline math
    final income    = FinanceCalculator.computeMonthlyIncome(transactions, month, year);
    final expenses  = FinanceCalculator.computeMonthlyExpenses(transactions, month, year);
    final net       = FinanceCalculator.computeMonthlyNet(transactions, month, year);
    final rate      = FinanceCalculator.computeMonthlySavingsRate(transactions, month, year);
    final byCategory= FinanceCalculator.computeSpendingByCategory(transactions, month, year);

    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (ctx) => [
        // Header
        pw.Text('Budget Report — $monthName', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 16),

        // Summary table
        pw.Table.fromTextArray(
          headers: ['', 'Amount'],
          data: [
            ['Total Income',   CurrencyFormatter.format(income)],
            ['Total Expenses', CurrencyFormatter.format(expenses)],
            ['Net Saved',      CurrencyFormatter.format(net)],
            ['Savings Rate',   income > 0 ? '${rate.toStringAsFixed(1)}%' : '—'],
          ],
        ),
        pw.SizedBox(height: 24),

        // Spending by category
        pw.Text('Spending by Category', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Table.fromTextArray(
          headers: ['Category', 'Spent', 'Budget', 'Status'],
          data: byCategory.entries.map((e) {
            final cat = categories.firstWhere((c) => c.id == e.key,
                orElse: () => Category()..name = 'Unknown');
            final budget = budgets.firstWhere(
                (b) => b.categoryId == e.key && b.month == month && b.year == year,
                orElse: () => Budget()..limitAmount = 0);
            final util = FinanceCalculator.computeBudgetUtilization(e.value, budget.limitAmount);
            return [
              '${cat.emoji} ${cat.name}',
              CurrencyFormatter.format(e.value),
              budget.limitAmount > 0 ? CurrencyFormatter.format(budget.limitAmount) : 'No limit',
              budget.limitAmount > 0 ? FinanceCalculator.budgetStatusLabel(util) : '—',
            ];
          }).toList(),
        ),
        pw.SizedBox(height: 24),

        // Transaction list
        pw.Text('All Transactions', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Table.fromTextArray(
          headers: ['Date', 'Type', 'Category', 'Amount', 'Note'],
          data: transactions
            .where((t) => t.date.month == month && t.date.year == year)
            .toList()
            ..sort((a, b) => b.date.compareTo(a.date))
            ..map((t) {
              final cat = t.isSplit ? 'Split'
                : categories.firstWhere((c) => c.id == t.categoryId,
                    orElse: () => Category()..name = 'Unknown').name;
              return [
                DateFormat('dd MMM').format(t.date),
                t.type == 'income' ? 'Income' : 'Expense',
                cat,
                (t.type == 'income' ? '+' : '-') + CurrencyFormatter.format(t.amount),
                t.note ?? '',
              ];
            }).toList(),
        ),
      ],
    ));

    // Save to temp directory
    final dir  = await getTemporaryDirectory();
    final file = File('${dir.path}/budget_${monthName.replaceAll(' ', '_')}.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }
}
```

After generating, share via: `await Printing.sharePdf(bytes: await file.readAsBytes(), filename: file.path.split('/').last);`

---

## STATE MANAGEMENT

Key Riverpod providers (all `@riverpod`):

```dart
// Raw
@riverpod List<Transaction>   transactions(ref)   => Hive.box<Transaction>('transactions').values.toList()..sort((a,b) => b.date.compareTo(a.date));
@riverpod List<Budget>        budgets(ref)         => Hive.box<Budget>('budgets').values.toList();
@riverpod List<Category>      categories(ref)      => Hive.box<Category>('categories').values.where((c) => !c.isArchived).toList();
@riverpod List<Preset>        presets(ref)         => Hive.box<Preset>('presets').values.toList()..sort((a,b) => a.sortOrder.compareTo(b.sortOrder));
@riverpod List<PlannedExpense> plannedExpenses(ref) => Hive.box<PlannedExpense>('planned').values.where((p) => !p.isCompleted).toList()..sort((a,b) => a.dueDate.compareTo(b.dueDate));

// Computed
@riverpod double cashOnHand(ref)                 => FinanceCalculator.computeCashOnHand(ref.watch(transactionsProvider));
@riverpod MonthSummary currentMonthSummary(ref)  { /* income, expenses, net, savingsRate for now.month/year */ }
@riverpod double? spendingForecast(ref)          => FinanceCalculator.computeMonthlySpendingForecast(ref.watch(transactionsProvider), DateTime.now());
@riverpod List<SmartInsight> smartInsights(ref)  { /* calls generateInsights with all data */ }
@riverpod List<BudgetStatus> currentMonthBudgetStatuses(ref) { /* computes effectiveLimit using rollover */ }
@riverpod YearToDate yearToDate(ref)             => FinanceCalculator.computeYearToDate(ref.watch(transactionsProvider), DateTime.now().year);

// Parameterized
@riverpod Map<String,double> spendingByCategory(ref, int month, int year) { ... }
@riverpod List<WeeklyDataPoint> weeklyBreakdown(ref, int month, int year) { ... }
@riverpod MonthComparison monthComparison(ref, int mA, int yA, int mB, int yB) { ... }
```

**Rule**: Providers call `FinanceCalculator`. Widgets call providers. No widget does math.

---

## MAIN.DART — INITIALIZATION

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  // Register all adapters
  Hive.registerAdapter(TransactionAdapter());
  Hive.registerAdapter(SplitItemAdapter());
  Hive.registerAdapter(BudgetAdapter());
  Hive.registerAdapter(CategoryAdapter());
  Hive.registerAdapter(PresetAdapter());
  Hive.registerAdapter(PlannedExpenseAdapter());
  Hive.registerAdapter(MonthlyReviewAdapter());

  // Open all boxes
  await Future.wait([
    Hive.openBox<Transaction>('transactions'),
    Hive.openBox<Budget>('budgets'),
    Hive.openBox<Category>('categories'),
    Hive.openBox<Preset>('presets'),
    Hive.openBox<PlannedExpense>('planned'),
    Hive.openBox<MonthlyReview>('reviews'),
    Hive.openBox('prefs'),
  ]);

  // Seed categories if first launch
  if (Hive.box<Category>('categories').isEmpty) {
    _seedDefaultCategories();
  }

  runApp(ProviderScope(child: BudgetApp()));
}
```

`BudgetApp` must be a `ConsumerStatefulWidget` implementing `WidgetsBindingObserver` to handle app lifecycle for lock state.

---

## ANIMATIONS & POLISH

1. **Money counters**: `TweenAnimationBuilder<double>` 0→value, 800ms, `easeOutCubic`. On update: old value → new value.
2. **List stagger**: `flutter_animate` `.fadeIn(delay:(i*40).ms).slideY(begin:0.08)`. Max 10 items animated.
3. **Progress bars**: `TweenAnimationBuilder`, 400ms, `easeOutCubic`.
4. **Charts**: `fl_chart` built-in 500ms animation.
5. **FAB expand**: spring physics, background `AnimatedOpacity(0.3)`.
6. **Bottom sheets**: `DraggableScrollableSheet`, spring `(mass:1, stiffness:180, damping:25)`.
7. **Haptics**: `lightImpact` on taps, `selectionClick` on toggles/tabs, `mediumImpact` on save, `heavyImpact` on delete.
8. **Empty states**: inline SVG illustrations per screen. Never blank.
9. **Shimmer**: 200ms on cold start.
10. **Insight cards**: horizontal `PageView` with dot indicators. Auto-scroll every 4s (pauses if user swipes).

---

## EDGE CASES & VALIDATION

| Scenario | Behavior |
|---|---|
| Split total ≠ entered amount | Inline error: "Split amounts must add up to ₹X" — block submit |
| Split with < 2 items | Inline error: "Add at least 2 items to split" — block submit |
| Preset with deleted category | Show "Category removed" on preset chip; block use until preset is edited |
| Planned expense past due | Shown in red with "Overdue" chip; not auto-deleted |
| Rollover: previous month had no budget | `prevMonthLimit = 0`, rollover = 0; effective limit = base limit |
| Rollover: previous month over budget | `prevMonthSpent > prevMonthLimit` → rollover = 0 (never negative) |
| `computeMonthlySpendingForecast` on day 1 with no transactions | Returns `0.0` (not null), shown as ₹0 |
| Receipt image file deleted externally | Show broken image icon placeholder; do not crash |
| PDF generation fails | Show snackbar error "Could not generate PDF — try again" |
| Auth cancelled by user | Lock screen stays; show "Tap to unlock" — no auto-dismiss |
| Monthly review for month with no transactions | Shows ₹0 for all computed values; notes field still editable |
| Category archived but referenced by preset | Hide preset from dashboard; show warning in preset manager |

---

## VERIFICATION CHECKLIST

1. **Cash balance**: Income ₹50,000 → Cash on Hand ₹50,000. Expense ₹12,000 → ₹38,000. Expense ₹5,000 → ₹33,000. ✓

2. **Split transaction**: One expense ₹800 split: Food ₹500 + Personal Care ₹300. Food spending by category = ₹500. Personal Care = ₹300. Total expenses = ₹800. Cash on Hand decreases by ₹800. ✓

3. **Rollover budget**: June Food budget ₹8,000, spent ₹5,000. July Food budget ₹8,000, rollover ON. July effective limit = ₹8,000 + ₹3,000 = ₹11,000. ✓

4. **Rollover — over budget**: June Food ₹8,000, spent ₹10,000. July rollover ON. Rollover = max(0, 8000−10000) = 0. July effective limit = ₹8,000. ✓

5. **50/30/20 suggestion**: Income ₹60,000 → Needs ₹30,000, Wants ₹18,000, Savings ₹12,000. ✓

6. **Forecast**: Day 10 of June, ₹10,000 spent so far. Daily rate = ₹1,000. 30-day month. Forecast = ₹30,000. ✓

7. **Savings rate**: Income ₹50,000, expenses ₹30,000 → rate = 40.00%. Zero income → rate shows "—". ✓

8. **Month comparison**: May (income ₹40K, expense ₹25K) vs June (income ₹50K, expense ₹30K) → income delta +₹10,000 (+25.0%), expense delta +₹5,000 (+20.0%), savings delta +₹5,000 (+33.3%). ✓

9. **Weekly breakdown**: June 1–7 = Week 1, June 8–14 = Week 2, etc. Spending for each week matches sum of daily transactions. ✓

10. **YTD**: Sum of all income/expenses Jan–current month equals `computeYearToDate().totalIncome/totalExpenses`. ✓

11. **Preset**: Create preset "Auto ₹50 Transport". Tap on dashboard → Add Expense sheet opens with ₹50, Transport category, pre-filled. Change amount to ₹60. Save. Preset still shows ₹50. ✓

12. **App lock**: Enable lock. Press home, re-open app → lock overlay shown. Authenticate → overlay dismissed. ✓

---

## IMPLEMENTATION ORDER

Build strictly in this sequence — each step must compile before proceeding:

1. `pubspec.yaml` + `AndroidManifest.xml` changes → `flutter pub get`
2. `core/theme/` — colors, text styles, light + dark ThemeData
3. `models/` — all 7 Hive models → `build_runner`
4. `core/utils/finance_calculator.dart` — pure functions, zero Flutter imports
5. `core/utils/currency_formatter.dart`
6. `core/widgets/` — GlassCard, AppButton, AmountDisplay, EmptyState, SectionHeader
7. `providers/` — all Riverpod providers → `build_runner`
8. `core/services/auth_service.dart` — local_auth wrapper
9. `core/services/pdf_service.dart` — PDF generation
10. `core/router/app_router.dart` — GoRouter with onboarding guard
11. `main.dart` — Hive init, seeding, ProviderScope, WidgetsBindingObserver for lock
12. `features/onboarding/` — 4 screens, persist on complete
13. `features/auth/` — lock overlay widget, lifecycle observer hook
14. `features/dashboard/` — all sections including presets row, insights, forecast, planned preview
15. `features/transactions/` — list, detail, add income sheet, add expense sheet with split UI + receipt
16. `features/presets/` — preset manager screen
17. `features/budgets/` — month nav, rollover display, copy last month, 50/30/20 banner
18. `features/planned/` — planned expenses CRUD
19. `features/analytics/` — all chart sections including weekly + YTD
20. `features/review/` — monthly review screen + auto-generated summary
21. `features/categories/` — category manager
22. `features/settings/` — all settings including lock toggle, CSV + PDF export
23. Animation pass — stagger, counters, progress bars, insight card auto-scroll
24. Dark mode audit — every screen in dark mode
25. Run full verification checklist — fix any calculation discrepancy before done

---

## ABSOLUTE RULES

1. **No hardcoded monetary values.** Run `grep -r "1000\|5000\|50000" lib/` — all must come from user data.
2. **No `TODO`, `FIXME`, or placeholder comments** in final output.
3. **All money display** goes through `CurrencyFormatter`. No `.toStringAsFixed()` on amounts in UI.
4. **All calculations** go through `FinanceCalculator`. No arithmetic in widgets or providers.
5. **Split transaction validation**: sum of `splitItems.amount` must exactly equal `transaction.amount` — enforced at save time with an assertion.
6. **Rollover calculation**: never store the rollover amount — always recompute from previous month's budget + spending.
7. **Empty states** exist on every list, chart, and section. No blank screens.
8. **Dark mode** explicitly handled — not auto-inverted.
9. **App lock** must use `local_auth` with `biometricOnly: false` — the native device credential, not a custom PIN.
10. The app must **compile and run without errors** on Android.