import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/finance_calculator.dart';
import '../../core/utils/category_icon_mapper.dart';
import '../../core/widgets/amount_display.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/empty_state.dart';
import '../../models/category.dart';
import '../../providers/hive_providers.dart';
import '../transactions/add_transaction_sheet.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _fabExpanded = false;

  @override
  Widget build(BuildContext context) {
    final isDark        = Theme.of(context).brightness == Brightness.dark;
    final prefs         = ref.watch(prefsProvider).valueOrNull;
    final now           = DateTime.now();
    final greeting      = _greeting(now.hour);
    final userName      = prefs?.userName ?? '';
    final cashOnHand    = ref.watch(cashOnHandProvider);
    final monthSummary  = ref.watch(currentMonthSummaryProvider);
    final forecast      = ref.watch(spendingForecastProvider);
    final insights      = ref.watch(smartInsightsProvider);
    final categories    = ref.watch(categoriesProvider).valueOrNull ?? [];
    final txns          = ref.watch(transactionsProvider).valueOrNull ?? [];
    final planned       = ref.watch(plannedExpensesProvider).valueOrNull ?? [];
    final budgetStatuses = ref.watch(budgetStatusesProvider((month: now.month, year: now.year)));

    final recentTxns    = txns.take(5).toList();
    final upcomingPlanned = planned.take(3).toList();

    // Last month expenses for forecast comparison
    final prevMonth = DateTime(now.year, now.month - 1);
    final prevMonthExp = FinanceCalculator.computeMonthlyExpenses(txns, prevMonth.month, prevMonth.year);

    final accent = isDark ? AppColors.darkAccent : AppColors.accent;

    return Scaffold(
      body: GestureDetector(
        onTap: () { if (_fabExpanded) setState(() => _fabExpanded = false); },
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              floating: true,
              expandedHeight: 80,
              toolbarHeight: 70,
              backgroundColor: (isDark ? AppColors.darkBackground : AppColors.background).withValues(alpha: 0.95),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$greeting${userName.isNotEmpty ? ', $userName' : ''}',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('EEEE, d MMMM').format(now),
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ],
              ),
              actions: [
                Container(
                  margin: const EdgeInsets.only(right: 16),
                  decoration: BoxDecoration(
                    color: (isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.notifications_none_rounded, size: 22),
                    onPressed: () {},
                  ),
                ),
              ],
            ),

            SliverPadding(
              padding: const EdgeInsets.only(bottom: 120),
              sliver: SliverList(
                delegate: SliverChildListDelegate([

                  // ── Metallic Hero Credit Card ──────────────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: isDark ? 0.35 : 0.25),
                            blurRadius: 28,
                            offset: const Offset(0, 10),
                            spreadRadius: -4,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: isDark ? AppColors.darkHeroGradient : AppColors.heroGradient,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Stack(
                            children: [
                              // Background decorative circles
                              Positioned(
                                right: -30,
                                top: -30,
                                child: Container(
                                  width: 160,
                                  height: 160,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withValues(alpha: 0.08),
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 40,
                                bottom: -40,
                                child: Container(
                                  width: 120,
                                  height: 120,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withValues(alpha: 0.05),
                                  ),
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.18),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.account_balance_wallet, color: Colors.white, size: 14),
                                            const SizedBox(width: 6),
                                            Text(
                                              'NET BALANCE',
                                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                                color: Colors.white,
                                                letterSpacing: 1.2,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Spacer(),
                                      const Icon(Icons.nfc_rounded, color: Colors.white70, size: 24),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
                                  AmountDisplay(
                                    amount: cashOnHand,
                                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                                      color: Colors.white,
                                      fontSize: 38,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    colorOverride: Colors.white,
                                  ),
                                  const SizedBox(height: 20),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => showAddTransactionSheet(context, type: 'income'),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(alpha: 0.2),
                                              borderRadius: BorderRadius.circular(16),
                                            ),
                                            child: const Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(Icons.add_rounded, color: Colors.white, size: 18),
                                                SizedBox(width: 6),
                                                Text('Add Cash', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => showAddTransactionSheet(context, type: 'expense'),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: BorderRadius.circular(16),
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(Icons.arrow_upward_rounded, color: isDark ? AppColors.darkBackground : AppColors.primary, size: 18),
                                                const SizedBox(width: 6),
                                                Text('Expense', style: TextStyle(color: isDark ? AppColors.darkBackground : AppColors.primary, fontWeight: FontWeight.w700, fontSize: 13)),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.1),

                  const SizedBox(height: 16),

                  // ── This Month Grid Cards ─────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: _MetricCard(
                            label: 'TOTAL IN',
                            amount: monthSummary.income,
                            color: AppColors.incomeColor(isDark),
                            icon: Icons.south_west_rounded,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MetricCard(
                            label: 'TOTAL OUT',
                            amount: monthSummary.expenses,
                            color: AppColors.expenseColor(isDark),
                            icon: Icons.north_east_rounded,
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 100.ms, duration: 400.ms).slideY(begin: 0.08),

                  const SizedBox(height: 12),

                  // ── Monthly Net + Savings Rate ──────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: GlassCard(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('NET SAVED THIS MONTH', style: Theme.of(context).textTheme.labelSmall),
                              const SizedBox(height: 6),
                              AmountDisplay(
                                amount: monthSummary.net,
                                style: Theme.of(context).textTheme.headlineLarge,
                                showSign: true,
                              ),
                            ],
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: (monthSummary.savingsRate >= 0
                                  ? AppColors.incomeColor(isDark)
                                  : AppColors.expenseColor(isDark)).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('Savings Rate', style: Theme.of(context).textTheme.labelSmall),
                                const SizedBox(height: 2),
                                Text(
                                  monthSummary.income > 0
                                      ? '${monthSummary.savingsRate.toStringAsFixed(1)}%'
                                      : '—',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: monthSummary.savingsRate >= 0
                                        ? AppColors.incomeColor(isDark)
                                        : AppColors.expenseColor(isDark),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ).animate().fadeIn(delay: 150.ms, duration: 400.ms).slideY(begin: 0.08),

                  // ── Spending Forecast ───────────────────────────
                  if (forecast != null && txns.where((t) => t.date.month == now.month).length >= 3) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: GlassCard(
                        padding: const EdgeInsets.all(18),
                        glowColor: AppColors.accentPurple,
                        child: Row(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'FORECAST (${DateFormat('MMMM').format(now).toUpperCase()})',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                                const SizedBox(height: 6),
                                AmountDisplay(
                                  amount: forecast,
                                  style: Theme.of(context).textTheme.headlineLarge,
                                  colorOverride: prevMonthExp > 0 && forecast > prevMonthExp
                                      ? AppColors.expenseColor(isDark)
                                      : AppColors.incomeColor(isDark),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.accentPurple.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.auto_awesome_rounded, color: AppColors.accentPurple, size: 24),
                            ),
                          ],
                        ),
                      ),
                    ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
                  ],

                  // ── Smart Insights Carousel ─────────────────────
                  if (insights.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const SectionHeader(title: 'Smart Insights'),
                    SizedBox(
                      height: 105,
                      child: _InsightCarousel(insights: insights),
                    ),
                  ],

                  // ── Budget Snapshot ─────────────────────────────
                  if (budgetStatuses.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    SectionHeader(
                      title: 'Budget Status',
                      actionLabel: 'See all →',
                      onAction: () => context.go('/home/budgets'),
                    ),
                    SizedBox(
                      height: 140,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: budgetStatuses.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, i) {
                          final s = budgetStatuses[i];
                          final color = s.utilization >= 100
                              ? AppColors.expenseColor(isDark)
                              : s.utilization >= 70
                                  ? AppColors.accentOrange
                                  : AppColors.incomeColor(isDark);
                          return Container(
                            width: 170,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkSurface : AppColors.surface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isDark ? AppColors.darkDivider : AppColors.divider,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(s.category.emoji, style: const TextStyle(fontSize: 20)),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        s.category.name,
                                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 0, end: (s.utilization / 100).clamp(0.0, 1.0)),
                                    duration: const Duration(milliseconds: 600),
                                    curve: Curves.easeOutCubic,
                                    builder: (_, v, __) => LinearProgressIndicator(
                                      value: v,
                                      color: color,
                                      backgroundColor: color.withValues(alpha: 0.15),
                                      minHeight: 6,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Text(
                                      CurrencyFormatter.formatCompact(s.spent),
                                      style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      ' / ${CurrencyFormatter.formatCompact(s.effectiveLimit)}',
                                      style: Theme.of(context).textTheme.labelSmall,
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '${s.utilization.toStringAsFixed(0)}%',
                                        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],

                  // ── Upcoming Planned ────────────────────────────
                  if (upcomingPlanned.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    SectionHeader(
                      title: 'Upcoming Bills',
                      actionLabel: 'See all →',
                      onAction: () => context.go('/home/planned'),
                    ),
                    ...upcomingPlanned.asMap().entries.map((entry) {
                      final i = entry.key;
                      final p = entry.value;
                      final daysLeft = p.dueDate.difference(DateTime.now()).inDays;
                      final isOverdue = daysLeft < 0;
                      final isDueToday = daysLeft == 0;
                      final cat = categories.firstWhere(
                        (c) => c.id == p.categoryId,
                        orElse: () => Category()..emoji = '📦' ..name = '' ..id = '' ..colorHex = '#AEB6BF' ..type = 'expense',
                      );

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkSurface : AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isOverdue ? AppColors.expenseColor(isDark).withValues(alpha: 0.4)
                                  : isDueToday ? AppColors.accentOrange.withValues(alpha: 0.4)
                                  : isDark ? AppColors.darkDivider : AppColors.divider,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: (isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(CategoryIconMapper.getIcon(cat), size: 20, color: isDark ? AppColors.darkAccent : AppColors.accent),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.label, style: Theme.of(context).textTheme.titleMedium),
                                    const SizedBox(height: 2),
                                    Text(
                                      isOverdue ? 'Overdue' : isDueToday ? 'Due today' : 'Due in $daysLeft day${daysLeft == 1 ? '' : 's'}',
                                      style: TextStyle(
                                        color: isOverdue ? AppColors.expenseColor(isDark)
                                            : isDueToday ? AppColors.accentOrange
                                            : Theme.of(context).textTheme.labelMedium?.color,
                                        fontSize: 12,
                                        fontWeight: (isOverdue || isDueToday) ? FontWeight.w700 : FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                CurrencyFormatter.formatRound(p.amount),
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: AppColors.accentPurple,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ).animate().fadeIn(delay: (i * 40).ms).slideY(begin: 0.08),
                      );
                    }),
                  ],

                  // ── Recent Transactions ─────────────────────────
                  const SizedBox(height: 24),
                  SectionHeader(
                    title: 'Recent Activity',
                    actionLabel: 'See all →',
                    onAction: () => context.go('/home/transactions'),
                  ),
                  if (recentTxns.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      child: EmptyState(
                        emoji: '💸',
                        title: 'No transactions yet',
                        subtitle: 'Tap + to log your first income or expense',
                      ),
                    )
                  else
                    ...recentTxns.asMap().entries.map((entry) {
                      final i = entry.key;
                      final t = entry.value;
                      final cat = t.isSplit
                          ? (Category()..emoji = '🔀' ..name = 'Split' ..id = '' ..colorHex = '#4F46E5' ..type = 'expense')
                          : categories.firstWhere(
                              (c) => c.id == t.categoryId,
                              orElse: () => Category()..emoji = '📦' ..name = 'Unknown' ..id = '' ..colorHex = '#AEB6BF' ..type = 'expense',
                            );
                      final isIncome = t.type == 'income';

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkSurface : AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isDark ? AppColors.darkDivider : AppColors.divider,
                            ),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            leading: Container(
                              width: 46, height: 46,
                              decoration: BoxDecoration(
                                color: Color(int.parse('0x22${cat.colorHex.replaceAll('#', '')}')),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Center(
                                child: Icon(
                                  CategoryIconMapper.getIcon(cat),
                                  size: 22,
                                  color: Color(int.parse('0xFF${cat.colorHex.replaceAll('#', '')}')),
                                ),
                              ),
                            ),
                            title: Text(
                              t.note?.isNotEmpty == true ? t.note! : cat.name,
                              style: Theme.of(context).textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              _relativeDate(t.date),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            trailing: Text(
                              '${isIncome ? '+' : '-'}${CurrencyFormatter.formatRound(t.amount)}',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: isIncome ? AppColors.incomeColor(isDark) : AppColors.expenseColor(isDark),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onTap: () => context.go('/home/transactions/${t.id}'),
                          ),
                        ).animate().fadeIn(delay: (i * 40).ms).slideY(begin: 0.08),
                      );
                    }),

                ]),
              ),
            ),
          ],
        ),
      ),

      // ── Expandable Speed Dial FAB ─────────────────────────────
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 60), // keep above floating shell
        child: _ExpandableFab(
          expanded: _fabExpanded,
          onToggle: () => setState(() => _fabExpanded = !_fabExpanded),
          onAddIncome: () {
            setState(() => _fabExpanded = false);
            showAddTransactionSheet(context, type: 'income');
          },
          onAddExpense: () {
            setState(() => _fabExpanded = false);
            showAddTransactionSheet(context, type: 'expense');
          },
        ),
      ),
    );
  }

  String _greeting(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _relativeDate(DateTime d) {
    final now = DateTime.now();
    final diff = now.difference(d).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7)  return '$diff days ago';
    return DateFormat('d MMM').format(d);
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.amount, required this.color, required this.icon});
  final String label;
  final double amount;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: isDark ? AppColors.darkDivider : AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 14, color: color),
              ),
              const SizedBox(width: 8),
              Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 10),
          AmountDisplay(
            amount: amount,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
            colorOverride: color,
            compact: true,
          ),
        ],
      ),
    );
  }
}

class _InsightCarousel extends StatefulWidget {
  const _InsightCarousel({required this.insights});
  final List<SmartInsight> insights;

  @override
  State<_InsightCarousel> createState() => _InsightCarouselState();
}

class _InsightCarouselState extends State<_InsightCarousel> {
  final _ctrl = PageController();
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _startAutoScroll();
  }

  void _startAutoScroll() async {
    await Future.delayed(const Duration(seconds: 4));
    if (!mounted) return;
    final next = (_page + 1) % widget.insights.length;
    _ctrl.animateToPage(next, duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
    _startAutoScroll();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _ctrl,
            onPageChanged: (i) => setState(() => _page = i),
            itemCount: widget.insights.length,
            itemBuilder: (context, i) {
              final insight = widget.insights[i];
              Color bgColor;
              switch (insight.type) {
                case InsightType.positive: bgColor = AppColors.incomeColor(isDark).withValues(alpha: 0.12);
                case InsightType.warning:  bgColor = AppColors.expenseColor(isDark).withValues(alpha: 0.12);
                case InsightType.neutral:  bgColor = isDark ? AppColors.darkSurface : AppColors.surface;
              }
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: isDark ? AppColors.darkDivider : AppColors.divider,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant),
                          shape: BoxShape.circle,
                        ),
                        child: Text(insight.icon, style: const TextStyle(fontSize: 22)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          insight.text,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (widget.insights.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.insights.length, (i) => AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: _page == i ? 18 : 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: _page == i
                    ? (isDark ? AppColors.darkAccent : AppColors.accent)
                    : (isDark ? AppColors.darkDivider : AppColors.divider),
                borderRadius: BorderRadius.circular(3),
              ),
            )),
          ),
        ],
      ],
    );
  }
}

class _ExpandableFab extends StatelessWidget {
  const _ExpandableFab({
    required this.expanded,
    required this.onToggle,
    required this.onAddIncome,
    required this.onAddExpense,
  });
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onAddIncome;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkAccent : AppColors.accent;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (expanded) ...[
          _FabOption(
            label: '💵  Add Cash Received',
            color: AppColors.incomeColor(isDark),
            onTap: onAddIncome,
          ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.4),
          const SizedBox(height: 10),
          _FabOption(
            label: '💸  Add Expense Log',
            color: AppColors.expenseColor(isDark),
            onTap: onAddExpense,
          ).animate().fadeIn(delay: 50.ms, duration: 200.ms).slideY(begin: 0.4),
          const SizedBox(height: 10),
        ],
        FloatingActionButton(
          onPressed: () {
            HapticFeedback.lightImpact();
            onToggle();
          },
          elevation: 6,
          backgroundColor: accent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: AnimatedRotation(
            turns: expanded ? 0.125 : 0,
            duration: const Duration(milliseconds: 200),
            child: const Icon(Icons.add_rounded, size: 30),
          ),
        ),
      ],
    );
  }
}

class _FabOption extends StatelessWidget {
  const _FabOption({required this.label, required this.color, required this.onTap});
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
      ),
    );
  }
}
