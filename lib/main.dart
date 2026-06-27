import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'core/services/auth_service.dart';
import 'models/transaction.dart';
import 'models/split_item.dart';
import 'models/budget.dart';
import 'models/category.dart';
import 'models/preset.dart';
import 'models/planned_expense.dart';
import 'models/monthly_review.dart';
import 'providers/hive_providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock orientation to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await Hive.initFlutter();

  // Register all adapters
  Hive.registerAdapter(TransactionAdapter());
  Hive.registerAdapter(SplitItemAdapter());
  Hive.registerAdapter(BudgetAdapter());
  Hive.registerAdapter(CategoryAdapter());
  Hive.registerAdapter(PresetAdapter());
  Hive.registerAdapter(PlannedExpenseAdapter());
  Hive.registerAdapter(MonthlyReviewAdapter());

  // Open all boxes in parallel
  await Future.wait([
    Hive.openBox<Transaction>('transactions'),
    Hive.openBox<Budget>('budgets'),
    Hive.openBox<Category>('categories'),
    Hive.openBox<Preset>('presets'),
    Hive.openBox<PlannedExpense>('planned'),
    Hive.openBox<MonthlyReview>('reviews'),
    Hive.openBox('prefs'),
  ]);

  // Seed default categories on first launch
  if (Hive.box<Category>('categories').isEmpty) {
    await _seedDefaultCategories();
  }

  runApp(const ProviderScope(child: BudgetApp()));
}

Future<void> _seedDefaultCategories() async {
  const uuid = Uuid();
  final box = Hive.box<Category>('categories');

  final seeds = [
    ('Food & Dining',   '🍔', '#FF6B6B', 'expense'),
    ('Transportation',  '🚗', '#4ECDC4', 'expense'),
    ('Shopping',        '🛍️', '#45B7D1', 'expense'),
    ('Entertainment',   '🎬', '#96CEB4', 'expense'),
    ('Health',          '💊', '#FFEAA7', 'expense'),
    ('Utilities',       '💡', '#DDA0DD', 'expense'),
    ('Rent / EMI',      '🏠', '#98D8C8', 'expense'),
    ('Education',       '📚', '#F7DC6F', 'expense'),
    ('Travel',          '✈️', '#BB8FCE', 'expense'),
    ('Personal Care',   '💆', '#F1948A', 'expense'),
    ('Subscriptions',   '📱', '#85C1E9', 'expense'),
    ('Gifts',           '🎁', '#F0B27A', 'expense'),
    ('Miscellaneous',   '📦', '#AEB6BF', 'expense'),
    ('Cash Received',   '💵', '#2ECC71', 'income'),
  ];

  for (final (name, emoji, color, type) in seeds) {
    final cat = Category()
      ..id         = uuid.v4()
      ..name       = name
      ..emoji      = emoji
      ..colorHex   = color
      ..type       = type
      ..isSystem   = true
      ..isArchived = false;
    await box.put(cat.id, cat);
  }
}

class BudgetApp extends ConsumerStatefulWidget {
  const BudgetApp({super.key});

  @override
  ConsumerState<BudgetApp> createState() => _BudgetAppState();
}

class _BudgetAppState extends ConsumerState<BudgetApp>
    with WidgetsBindingObserver {
  // Tracks whether the lock screen should be shown
  final ValueNotifier<bool> _isLocked = ValueNotifier(false);
  bool _wasResumed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _isLocked.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final prefsAsync = ref.read(prefsProvider);
    final appLockEnabled = prefsAsync.valueOrNull?.appLockEnabled ?? false;

    if (state == AppLifecycleState.resumed && appLockEnabled && _wasResumed) {
      _isLocked.value = true;
      _authenticate();
    }
    if (state == AppLifecycleState.paused) {
      _wasResumed = true;
    }
  }

  Future<void> _authenticate() async {
    final ok = await AuthService.authenticate();
    if (ok) _isLocked.value = false;
    // If failed, lock overlay stays — user sees "Try Again"
  }

  @override
  Widget build(BuildContext context) {
    final prefsAsync  = ref.watch(prefsProvider);
    final router      = ref.watch(routerProvider);
    final darkModePref = prefsAsync.valueOrNull?.darkMode ?? 'system';

    ThemeMode themeMode;
    switch (darkModePref) {
      case 'light':  themeMode = ThemeMode.light;
      case 'dark':   themeMode = ThemeMode.dark;
      default:       themeMode = ThemeMode.system;
    }

    return ValueListenableBuilder<bool>(
      valueListenable: _isLocked,
      builder: (context, isLocked, child) {
        return MaterialApp.router(
          title: 'Budget App',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          routerConfig: router,
          builder: (context, routerChild) {
            return Stack(
              children: [
                routerChild ?? const SizedBox.shrink(),
                if (isLocked) _LockOverlay(onUnlock: _authenticate),
              ],
            );
          },
        );
      },
    );
  }
}

class _LockOverlay extends StatelessWidget {
  const _LockOverlay({required this.onUnlock});
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onUnlock,
      child: Container(
        color: Colors.black.withOpacity(0.95),
        child: const SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('🔒', style: TextStyle(fontSize: 64)),
              SizedBox(height: 24),
              Text(
                'Budget App',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Tap to unlock',
                style: TextStyle(color: Colors.white60, fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
