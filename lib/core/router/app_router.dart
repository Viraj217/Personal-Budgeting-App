import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/onboarding/onboarding_flow.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/transactions/transactions_screen.dart';
import '../../features/transactions/transaction_detail_screen.dart';
import '../../features/analytics/analytics_screen.dart';
import '../../features/budgets/budgets_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/settings/categories/category_manager_screen.dart';
import '../../features/settings/presets/preset_manager_screen.dart';
import '../../features/planned/planned_screen.dart';
import '../../features/review/monthly_review_screen.dart';
import '../../features/app_shell.dart';
import '../../providers/hive_providers.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final prefsAsync = ref.watch(prefsProvider);

  return GoRouter(
    initialLocation: '/home/dashboard',
    redirect: (context, state) {
      final onboardingDone = prefsAsync.valueOrNull?.onboardingDone ?? false;
      final isOnboarding   = state.matchedLocation.startsWith('/onboarding');
      if (!onboardingDone && !isOnboarding) return '/onboarding';
      if (onboardingDone && isOnboarding)   return '/home/dashboard';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingFlow(),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/home/dashboard',
            pageBuilder: (_, state) => _fade(const DashboardScreen(), state),
          ),
          GoRoute(
            path: '/home/transactions',
            pageBuilder: (_, state) => _fade(const TransactionsScreen(), state),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) =>
                    TransactionDetailScreen(id: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: '/home/analytics',
            pageBuilder: (_, state) => _fade(const AnalyticsScreen(), state),
          ),
          GoRoute(
            path: '/home/budgets',
            pageBuilder: (_, state) => _fade(const BudgetsScreen(), state),
          ),
          GoRoute(
            path: '/home/settings',
            pageBuilder: (_, state) => _fade(const SettingsScreen(), state),
            routes: [
              GoRoute(
                path: 'categories',
                builder: (_, __) => const CategoryManagerScreen(),
              ),
              GoRoute(
                path: 'presets',
                builder: (_, __) => const PresetManagerScreen(),
              ),
            ],
          ),
          GoRoute(
            path: '/home/planned',
            builder: (_, __) => const PlannedScreen(),
          ),
          GoRoute(
            path: '/home/review/:month/:year',
            builder: (_, state) => MonthlyReviewScreen(
              month: int.parse(state.pathParameters['month']!),
              year:  int.parse(state.pathParameters['year']!),
            ),
          ),
        ],
      ),
    ],
  );
});

CustomTransitionPage _fade(Widget child, GoRouterState state) {
  return CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
    transitionDuration: const Duration(milliseconds: 200),
  );
}
