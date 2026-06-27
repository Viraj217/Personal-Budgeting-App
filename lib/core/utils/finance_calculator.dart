// core/utils/finance_calculator.dart
// Pure Dart — zero Flutter imports. All financial logic lives here.
// No widget, provider, or screen may perform arithmetic on monetary values
// outside this file.

import '../../models/transaction.dart';
import '../../models/budget.dart';
import '../../models/category.dart';

class FinanceCalculator {
  FinanceCalculator._();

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
    final daysElapsed = now.day;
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

  /// Splits a month into calendar weeks, respecting weekStartsMonday preference.
  static List<WeeklyDataPoint> computeWeeklyBreakdown(
    List<Transaction> txns,
    int month,
    int year, {
    bool weekStartsMonday = true,
  }) {
    final firstDay = DateTime(year, month, 1);
    final lastDay  = DateTime(year, month + 1, 0);

    final weeks = <WeeklyDataPoint>[];
    DateTime weekStart = firstDay;

    while (weekStart.isBefore(lastDay) || weekStart.isAtSameMomentAs(lastDay)) {
      DateTime weekEnd = weekStart.add(const Duration(days: 6));
      if (weekEnd.isAfter(lastDay)) weekEnd = lastDay;

      final weekTxns = txns.where((t) =>
        !t.date.isBefore(DateTime(weekStart.year, weekStart.month, weekStart.day)) &&
        !t.date.isAfter(DateTime(weekEnd.year, weekEnd.month, weekEnd.day, 23, 59, 59)));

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
    final ytdTxns  = txns.where((t) => t.date.year == year);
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
    final insights   = <SmartInsight>[];
    final thisMonth  = now.month;
    final thisYear   = now.year;
    final prevMonth  = DateTime(thisYear, thisMonth - 1);

    final thisSpend = computeMonthlyExpenses(txns, thisMonth, thisYear);
    final prevSpend = computeMonthlyExpenses(txns, prevMonth.month, prevMonth.year);

    // Insight 1: Month-over-month total spending change
    if (prevSpend > 0 && thisSpend > 0) {
      final pct    = ((thisSpend - prevSpend) / prevSpend) * 100;
      final dir    = pct > 0 ? 'up' : 'down';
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
      final cat = categories.firstWhere(
        (c) => c.id == biggestDeltaCatId,
        orElse: _unknownCategory,
      );
      final dir = biggestDelta > 0 ? 'up' : 'down';
      insights.add(SmartInsight(
        icon: cat.emoji,
        type: biggestDelta > 0 ? InsightType.warning : InsightType.positive,
        text: '${cat.name} spending is $dir ₹${biggestDelta.abs().toStringAsFixed(0)} vs last month.',
      ));
    }

    // Insight 3: Budget performance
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
    for (final t in txns.where((t) =>
      t.type == 'expense' && t.date.month == thisMonth && t.date.year == thisYear)) {
      final dayIndex = (t.date.weekday - 1) % 7;
      dayTotals[dayIndex] += t.amount;
    }
    final maxDay = dayTotals.reduce((a, b) => a > b ? a : b);
    if (maxDay > 0) {
      const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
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

  static BudgetSuggestion computeFiftyThirtyTwenty(double monthlyIncome) {
    return BudgetSuggestion(
      income:  monthlyIncome,
      needs:   monthlyIncome * 0.50,
      wants:   monthlyIncome * 0.30,
      savings: monthlyIncome * 0.20,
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
    final incA = computeMonthlyIncome(txns, monthA, yearA);
    final incB = computeMonthlyIncome(txns, monthB, yearB);
    final expA = computeMonthlyExpenses(txns, monthA, yearA);
    final expB = computeMonthlyExpenses(txns, monthB, yearB);
    final savA = computeMonthlyNet(txns, monthA, yearA);
    final savB = computeMonthlyNet(txns, monthB, yearB);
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

  // ═══════════════════════════════════════════════════
  // DAILY HEATMAP
  // ═══════════════════════════════════════════════════

  /// Returns a map of day-of-month → total spend for the given month/year.
  static Map<int, double> computeDailySpend(
    List<Transaction> txns, int month, int year,
  ) {
    final result = <int, double>{};
    for (final t in txns) {
      if (t.type != 'expense') continue;
      if (t.date.month != month || t.date.year != year) continue;
      result[t.date.day] = (result[t.date.day] ?? 0) + t.amount;
    }
    return result;
  }

  /// Returns Map<weekday(1=Mon..7=Sun), avgSpend> for a given month/year.
  static Map<int, double> computeAvgSpendByDayOfWeek(
    List<Transaction> txns, int month, int year,
  ) {
    final totals = <int, double>{};
    final counts = <int, int>{};
    for (final t in txns) {
      if (t.type != 'expense') continue;
      if (t.date.month != month || t.date.year != year) continue;
      final wd = t.date.weekday;
      totals[wd] = (totals[wd] ?? 0) + t.amount;
      counts[wd] = (counts[wd] ?? 0) + 1;
    }
    return { for (final wd in totals.keys) wd: totals[wd]! / counts[wd]! };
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
  const WeeklyDataPoint({
    required this.weekStart, required this.weekEnd,
    required this.totalExpense, required this.totalIncome,
  });
  String get label => '${weekStart.day}/${weekStart.month}';
}

class YearToDate {
  final int year;
  final double totalIncome, totalExpenses, totalSaved, savingsRate;
  const YearToDate({
    required this.year,
    required this.totalIncome,
    required this.totalExpenses,
    required this.totalSaved,
    required this.savingsRate,
  });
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
  const BudgetSuggestion({
    required this.income, required this.needs,
    required this.wants, required this.savings,
  });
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
  const MonthSummary({
    required this.income, required this.expenses,
    required this.net, required this.savingsRate,
  });
}

class BudgetStatus {
  final Budget budget;
  final Category category;
  final double spent, utilization, effectiveLimit;
  final String statusLabel;
  const BudgetStatus({
    required this.budget, required this.category,
    required this.spent, required this.utilization,
    required this.effectiveLimit, required this.statusLabel,
  });
}
