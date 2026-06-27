// lib/providers/hive_providers.dart
//
// Riverpod providers that reactively watch Hive boxes via ValueListenableBuilder.
// Each raw provider uses Hive.box.listenable() so that UI rebuilds automatically
// whenever data is written to the box — no manual invalidation needed.
//
// Pattern: StreamProvider reads from a ValueListenable<Box> stream so the entire
// Riverpod graph re-evaluates on every Hive write.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/transaction.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../models/preset.dart';
import '../models/planned_expense.dart';
import '../models/monthly_review.dart';
import '../core/utils/finance_calculator.dart';

// ═══════════════════════════════════════════════════════════════════
// RAW PROVIDERS — backed by Hive listenable so they auto-refresh
// ═══════════════════════════════════════════════════════════════════

/// All transactions, newest first.
final transactionsProvider = StreamProvider<List<Transaction>>((ref) {
  final box = Hive.box<Transaction>('transactions');
  return box.watch().map((_) {
    return box.values.toList()..sort((a, b) => b.date.compareTo(a.date));
  }).startWith(box.values.toList()..sort((a, b) => b.date.compareTo(a.date)));
});

/// All budgets.
final budgetsProvider = StreamProvider<List<Budget>>((ref) {
  final box = Hive.box<Budget>('budgets');
  return box.watch().map((_) => box.values.toList())
    .startWith(box.values.toList());
});

/// All non-archived categories.
final categoriesProvider = StreamProvider<List<Category>>((ref) {
  final box = Hive.box<Category>('categories');
  return box.watch()
    .map((_) => box.values.where((c) => !c.isArchived).toList())
    .startWith(box.values.where((c) => !c.isArchived).toList());
});

/// All categories including archived (for settings/category manager).
final allCategoriesProvider = StreamProvider<List<Category>>((ref) {
  final box = Hive.box<Category>('categories');
  return box.watch().map((_) => box.values.toList()).startWith(box.values.toList());
});

/// Presets sorted by sortOrder.
final presetsProvider = StreamProvider<List<Preset>>((ref) {
  final box = Hive.box<Preset>('presets');
  return box.watch()
    .map((_) => box.values.toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)))
    .startWith(box.values.toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)));
});

/// Incomplete planned expenses, sorted by due date.
final plannedExpensesProvider = StreamProvider<List<PlannedExpense>>((ref) {
  final box = Hive.box<PlannedExpense>('planned');
  return box.watch()
    .map((_) => box.values.where((p) => !p.isCompleted).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate)))
    .startWith(box.values.where((p) => !p.isCompleted).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate)));
});

/// All planned expenses including completed.
final allPlannedExpensesProvider = StreamProvider<List<PlannedExpense>>((ref) {
  final box = Hive.box<PlannedExpense>('planned');
  return box.watch()
    .map((_) => box.values.toList()..sort((a, b) => a.dueDate.compareTo(b.dueDate)))
    .startWith(box.values.toList()..sort((a, b) => a.dueDate.compareTo(b.dueDate)));
});

/// All monthly reviews.
final monthlyReviewsProvider = StreamProvider<List<MonthlyReview>>((ref) {
  final box = Hive.box<MonthlyReview>('reviews');
  return box.watch().map((_) => box.values.toList()).startWith(box.values.toList());
});

// ═══════════════════════════════════════════════════════════════════
// COMPUTED PROVIDERS — derived from raw providers via FinanceCalculator
// ═══════════════════════════════════════════════════════════════════

/// All-time cash on hand.
final cashOnHandProvider = Provider<double>((ref) {
  final txnsAsync = ref.watch(transactionsProvider);
  return txnsAsync.when(
    data: (txns) => FinanceCalculator.computeCashOnHand(txns),
    loading: () => 0.0,
    error: (_, __) => 0.0,
  );
});

/// Current month summary (income, expenses, net, savingsRate).
final currentMonthSummaryProvider = Provider<MonthSummary>((ref) {
  final txnsAsync = ref.watch(transactionsProvider);
  final now = DateTime.now();
  return txnsAsync.when(
    data: (txns) => MonthSummary(
      income:      FinanceCalculator.computeMonthlyIncome(txns, now.month, now.year),
      expenses:    FinanceCalculator.computeMonthlyExpenses(txns, now.month, now.year),
      net:         FinanceCalculator.computeMonthlyNet(txns, now.month, now.year),
      savingsRate: FinanceCalculator.computeMonthlySavingsRate(txns, now.month, now.year),
    ),
    loading: () => const MonthSummary(income: 0, expenses: 0, net: 0, savingsRate: 0),
    error: (_, __) => const MonthSummary(income: 0, expenses: 0, net: 0, savingsRate: 0),
  );
});

/// Spending forecast for the current month.
final spendingForecastProvider = Provider<double?>((ref) {
  final txnsAsync = ref.watch(transactionsProvider);
  return txnsAsync.when(
    data: (txns) => FinanceCalculator.computeMonthlySpendingForecast(txns, DateTime.now()),
    loading: () => null,
    error: (_, __) => null,
  );
});

/// Smart insights (max 5).
final smartInsightsProvider = Provider<List<SmartInsight>>((ref) {
  final txnsAsync  = ref.watch(transactionsProvider);
  final budgetAsync = ref.watch(budgetsProvider);
  final catAsync   = ref.watch(categoriesProvider);
  return txnsAsync.when(
    data: (txns) => budgetAsync.when(
      data: (budgets) => catAsync.when(
        data: (cats) => FinanceCalculator.generateInsights(txns, budgets, cats, DateTime.now()),
        loading: () => [],
        error: (_, __) => [],
      ),
      loading: () => [],
      error: (_, __) => [],
    ),
    loading: () => [],
    error: (_, __) => [],
  );
});

/// Year-to-date summary for current year.
final yearToDateProvider = Provider<YearToDate>((ref) {
  final txnsAsync = ref.watch(transactionsProvider);
  return txnsAsync.when(
    data: (txns) => FinanceCalculator.computeYearToDate(txns, DateTime.now().year),
    loading: () => YearToDate(year: DateTime.now().year, totalIncome: 0, totalExpenses: 0, totalSaved: 0, savingsRate: 0),
    error: (_, __) => YearToDate(year: DateTime.now().year, totalIncome: 0, totalExpenses: 0, totalSaved: 0, savingsRate: 0),
  );
});

/// Budget statuses for a given month/year.
final budgetStatusesProvider = Provider.family<List<BudgetStatus>, ({int month, int year})>((ref, p) {
  final txnsAsync    = ref.watch(transactionsProvider);
  final budgetAsync  = ref.watch(budgetsProvider);
  final catAsync     = ref.watch(categoriesProvider);

  return txnsAsync.when(
    data: (txns) => budgetAsync.when(
      data: (budgets) => catAsync.when(
        data: (cats) {
          final monthBudgets = budgets.where((b) => b.month == p.month && b.year == p.year);
          final spending     = FinanceCalculator.computeSpendingByCategory(txns, p.month, p.year);

          return monthBudgets.map((b) {
            // Compute rollover
            final prevMonth  = DateTime(p.year, p.month - 1);
            final prevBudget = budgets.firstWhere(
              (pb) => pb.categoryId == b.categoryId && pb.month == prevMonth.month && pb.year == prevMonth.year,
              orElse: () => Budget()..limitAmount = 0,
            );
            final prevSpent = FinanceCalculator.computeSpendingByCategory(txns, prevMonth.month, prevMonth.year)[b.categoryId] ?? 0;
            final effective = FinanceCalculator.computeEffectiveBudgetLimit(
              baseLimit: b.limitAmount,
              isRollover: b.isRollover,
              prevMonthLimit: prevBudget.limitAmount,
              prevMonthSpent: prevSpent,
            );
            final spent       = spending[b.categoryId] ?? 0;
            final utilization = FinanceCalculator.computeBudgetUtilization(spent, effective);
            final cat         = cats.firstWhere(
              (c) => c.id == b.categoryId,
              orElse: () => Category()..id = '' ..name = 'Unknown' ..emoji = '📦' ..colorHex = '#AEB6BF' ..type = 'expense',
            );
            return BudgetStatus(
              budget: b,
              category: cat,
              spent: spent,
              utilization: utilization,
              effectiveLimit: effective,
              statusLabel: FinanceCalculator.budgetStatusLabel(utilization),
            );
          }).toList();
        },
        loading: () => [],
        error: (_, __) => [],
      ),
      loading: () => [],
      error: (_, __) => [],
    ),
    loading: () => [],
    error: (_, __) => [],
  );
});

/// Spending by category for a given month/year.
final spendingByCategoryProvider = Provider.family<Map<String, double>, ({int month, int year})>((ref, p) {
  final txnsAsync = ref.watch(transactionsProvider);
  return txnsAsync.when(
    data: (txns) => FinanceCalculator.computeSpendingByCategory(txns, p.month, p.year),
    loading: () => {},
    error: (_, __) => {},
  );
});

/// Weekly breakdown for a given month/year.
final weeklyBreakdownProvider = Provider.family<List<WeeklyDataPoint>, ({int month, int year})>((ref, p) {
  final txnsAsync = ref.watch(transactionsProvider);
  final prefsAsync = ref.watch(prefsProvider);
  return txnsAsync.when(
    data: (txns) => FinanceCalculator.computeWeeklyBreakdown(
      txns, p.month, p.year,
      weekStartsMonday: prefsAsync.valueOrNull?.weekStartsMonday ?? false,
    ),
    loading: () => [],
    error: (_, __) => [],
  );
});

/// Monthly expense trend for N months ending at ref.
final monthlyExpenseTrendProvider = Provider.family<List<MonthlyDataPoint>, ({DateTime ref, int numMonths})>((ref, p) {
  final txnsAsync = ref.watch(transactionsProvider);
  return txnsAsync.when(
    data: (txns) => FinanceCalculator.computeMonthlyExpenseTrend(txns, p.ref, p.numMonths),
    loading: () => [],
    error: (_, __) => [],
  );
});

/// Monthly income trend.
final monthlyIncomeTrendProvider = Provider.family<List<MonthlyDataPoint>, ({DateTime ref, int numMonths})>((ref, p) {
  final txnsAsync = ref.watch(transactionsProvider);
  return txnsAsync.when(
    data: (txns) => FinanceCalculator.computeMonthlyIncomeTrend(txns, p.ref, p.numMonths),
    loading: () => [],
    error: (_, __) => [],
  );
});

/// Month comparison.
final monthComparisonProvider = Provider.family<MonthComparison, ({int monthA, int yearA, int monthB, int yearB})>((ref, p) {
  final txnsAsync = ref.watch(transactionsProvider);
  return txnsAsync.when(
    data: (txns) => FinanceCalculator.compareMonths(txns, p.monthA, p.yearA, p.monthB, p.yearB),
    loading: () => const MonthComparison(
      incomeA: 0, incomeB: 0, expenseA: 0, expenseB: 0,
      savingsA: 0, savingsB: 0, savingsRateA: 0, savingsRateB: 0,
      incomeDelta: 0, expenseDelta: 0, savingsDelta: 0,
    ),
    error: (_, __) => const MonthComparison(
      incomeA: 0, incomeB: 0, expenseA: 0, expenseB: 0,
      savingsA: 0, savingsB: 0, savingsRateA: 0, savingsRateB: 0,
      incomeDelta: 0, expenseDelta: 0, savingsDelta: 0,
    ),
  );
});

/// Daily spend heatmap for a month.
final dailySpendProvider = Provider.family<Map<int, double>, ({int month, int year})>((ref, p) {
  final txnsAsync = ref.watch(transactionsProvider);
  return txnsAsync.when(
    data: (txns) => FinanceCalculator.computeDailySpend(txns, p.month, p.year),
    loading: () => {},
    error: (_, __) => {},
  );
});

// ═══════════════════════════════════════════════════════════════════
// PREFERENCES PROVIDER
// ═══════════════════════════════════════════════════════════════════

// Pref keys
const _keyUserName         = 'userName';
const _keyOnboardingDone   = 'onboardingDone';
const _keyDarkMode         = 'darkMode';
const _keyWeekStartsMonday = 'weekStartsMonday';
const _keyAppLockEnabled   = 'appLockEnabled';

class AppPrefs {
  final String? userName;
  final bool onboardingDone;
  final String darkMode;       // 'light' | 'dark' | 'system'
  final bool weekStartsMonday;
  final bool appLockEnabled;

  const AppPrefs({
    this.userName,
    this.onboardingDone = false,
    this.darkMode = 'system',
    this.weekStartsMonday = false,
    this.appLockEnabled = false,
  });
}

final prefsProvider = StreamProvider<AppPrefs>((ref) {
  final box = Hive.box('prefs');
  AppPrefs _read() => AppPrefs(
    userName:         box.get(_keyUserName),
    onboardingDone:   box.get(_keyOnboardingDone, defaultValue: false),
    darkMode:         box.get(_keyDarkMode, defaultValue: 'system'),
    weekStartsMonday: box.get(_keyWeekStartsMonday, defaultValue: false),
    appLockEnabled:   box.get(_keyAppLockEnabled, defaultValue: false),
  );
  return box.watch().map((_) => _read()).startWith(_read());
});

// ═══════════════════════════════════════════════════════════════════
// PREF WRITE HELPERS
// ═══════════════════════════════════════════════════════════════════

Future<void> setUserName(String name) async {
  await Hive.box('prefs').put(_keyUserName, name);
}

Future<void> setOnboardingDone(bool done) async {
  await Hive.box('prefs').put(_keyOnboardingDone, done);
}

Future<void> setDarkMode(String mode) async {
  await Hive.box('prefs').put(_keyDarkMode, mode);
}

Future<void> setWeekStartsMonday(bool value) async {
  await Hive.box('prefs').put(_keyWeekStartsMonday, value);
}

Future<void> setAppLockEnabled(bool value) async {
  await Hive.box('prefs').put(_keyAppLockEnabled, value);
}

// startWith extension to seed the stream before first Hive event
extension _StartWith<T> on Stream<T> {
  Stream<T> startWith(T value) async* {
    yield value;
    yield* this;
  }
}
