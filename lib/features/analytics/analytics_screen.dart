import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/category_icon_mapper.dart';
import '../../core/utils/finance_calculator.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/section_header.dart';
import '../../models/category.dart';
import '../../providers/hive_providers.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  int _periodMonths = 6; // 3 | 6 | 12
  int _touchedDonutIdx = -1;
  final DateTime _selectedMonth = DateTime.now();

  // Month comparison
  DateTime _compareA = DateTime.now();
  DateTime _compareB = DateTime(DateTime.now().year, DateTime.now().month - 1);
  String? _selectedCategoryTrend;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now    = DateTime.now();
    final cats   = ref.watch(categoriesProvider).valueOrNull ?? [];
    final txns   = ref.watch(transactionsProvider).valueOrNull ?? [];

    final expTrend = ref.watch(monthlyExpenseTrendProvider((ref: now, numMonths: _periodMonths)));
    final incTrend = ref.watch(monthlyIncomeTrendProvider((ref: now, numMonths: _periodMonths)));
    final ytd      = ref.watch(yearToDateProvider);
    final weekly   = ref.watch(weeklyBreakdownProvider((month: now.month, year: now.year)));
    final spending = ref.watch(spendingByCategoryProvider((month: now.month, year: now.year)));
    final comparison = ref.watch(monthComparisonProvider((
      monthA: _compareA.month, yearA: _compareA.year,
      monthB: _compareB.month, yearB: _compareB.year,
    )));
    final dailySpend = ref.watch(dailySpendProvider((month: _selectedMonth.month, year: _selectedMonth.year)));
    final accent = isDark ? AppColors.darkAccent : AppColors.accent;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics & Intelligence'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [3, 6, 12].map((m) => GestureDetector(
                  onTap: () => setState(() => _periodMonths = m),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _periodMonths == m ? accent : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${m}M',
                      style: TextStyle(
                        color: _periodMonths == m ? Colors.white : Theme.of(context).textTheme.labelMedium?.color,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                )).toList(),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),

            // ── Section A: Income vs Expense Trend ───────────────
            const SectionHeader(title: 'Cash Flow Spline'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GlassCard(
                padding: const EdgeInsets.fromLTRB(16, 16, 20, 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _LegendDot(color: AppColors.incomeColor(isDark), label: 'Income'),
                        const SizedBox(width: 16),
                        _LegendDot(color: AppColors.expenseColor(isDark), label: 'Expense'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 200,
                      child: expTrend.isEmpty
                          ? const EmptyState(emoji: '📈', title: 'No trend data', subtitle: 'Add transactions to visualize cash flow trends')
                          : LineChart(_buildLineTrendData(expTrend, incTrend, isDark)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Section B: Monthly Net Bar Chart ─────────────────
            const SectionHeader(title: 'Monthly Net Savings'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GlassCard(
                padding: const EdgeInsets.all(20),
                child: expTrend.isEmpty
                    ? const EmptyState(emoji: '📊', title: 'No data', subtitle: '')
                    : _NetSavingsInsightSection(expTrend: expTrend, incTrend: incTrend, isDark: isDark, chartData: _buildNetBarData(expTrend, incTrend, isDark)),
              ),
            ),
            const SizedBox(height: 24),

            // ── Section C: Spending Breakdown ────────────────────
            const SectionHeader(title: 'Category Allocation'),
            if (spending.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: EmptyState(emoji: '🍩', title: 'No spending yet', subtitle: 'Add expenses to view breakdown'),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GlassCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 210,
                        child: PieChart(
                          PieChartData(
                            pieTouchData: PieTouchData(
                              touchCallback: (event, resp) {
                                setState(() {
                                  _touchedDonutIdx = resp?.touchedSection?.touchedSectionIndex ?? -1;
                                });
                              },
                            ),
                            sections: _buildDonutSections(spending, cats, isDark),
                            centerSpaceRadius: 62,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ..._buildTopCategoriesList(spending, cats, context, isDark),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),

            // ── Section D: Weekly Breakdown ──────────────────────
            const SectionHeader(title: 'Weekly Distribution'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GlassCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 160,
                      child: weekly.isEmpty
                          ? const EmptyState(emoji: '📊', title: 'No data', subtitle: '')
                          : BarChart(_buildWeeklyBarData(weekly, isDark)),
                    ),
                    if (weekly.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Builder(builder: (context) {
                        final maxWeek = weekly.reduce((a, b) => a.totalExpense > b.totalExpense ? a : b);
                        final idx = weekly.indexOf(maxWeek) + 1;
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.star_rounded, size: 16, color: AppColors.accentOrange),
                              const SizedBox(width: 8),
                              Text(
                                'Peak week: W$idx (${CurrencyFormatter.formatRound(maxWeek.totalExpense)})',
                                style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Section E: Year-to-Date ──────────────────────────
            SectionHeader(title: 'Year to Date ${now.year} Summary'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _YtdCard(ytd: ytd, isDark: isDark),
            ),
            const SizedBox(height: 24),

            // ── Section F: Month Comparison ──────────────────────
            const SectionHeader(title: 'Comparative Analysis'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GlassCard(
                padding: const EdgeInsets.all(20),
                child: _MonthComparisonCard(
                  comparison: comparison,
                  monthA: _compareA,
                  monthB: _compareB,
                  isDark: isDark,
                  onChangedA: (d) => setState(() => _compareA = d),
                  onChangedB: (d) => setState(() => _compareB = d),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Section G: Daily Heatmap ─────────────────────────
            const SectionHeader(title: 'Daily Heatmap Calendar'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GlassCard(
                padding: const EdgeInsets.all(20),
                child: _HeatmapCalendar(
                  month: _selectedMonth,
                  dailySpend: dailySpend,
                  isDark: isDark,
                  onDayTap: (day) {
                    final dayTxns = txns.where((t) =>
                      t.type == 'expense' &&
                      t.date.year == _selectedMonth.year &&
                      t.date.month == _selectedMonth.month &&
                      t.date.day == day,
                    ).toList();
                    if (dayTxns.isNotEmpty) {
                      showModalBottomSheet(
                        context: context,
                        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
                        builder: (_) => _DayTransactionsSheet(txns: dayTxns, cats: cats, day: day, month: _selectedMonth),
                      );
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Section H: Day-of-Week Analysis ─────────────────
            const SectionHeader(title: 'Day-of-Week Spending'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GlassCard(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  height: 140,
                  child: BarChart(_buildDayOfWeekBar(
                    FinanceCalculator.computeAvgSpendByDayOfWeek(txns, now.month, now.year),
                    isDark,
                  )),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Section I: Category Trend ────────────────────────
            const SectionHeader(title: 'Category 12-Month Trend'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: DropdownButtonFormField<String>(
                initialValue: _selectedCategoryTrend,
                decoration: InputDecoration(
                  hintText: 'Select a category to inspect',
                  fillColor: isDark ? AppColors.darkSurface : AppColors.surface,
                ),
                items: cats
                    .where((c) => c.type == 'expense' || c.type == 'both')
                    .map((c) => DropdownMenuItem(value: c.id, child: Text('${c.emoji} ${c.name}')))
                    .toList(),
                onChanged: (v) => setState(() => _selectedCategoryTrend = v),
              ),
            ),
            if (_selectedCategoryTrend != null) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GlassCard(
                  padding: const EdgeInsets.all(20),
                  child: SizedBox(
                    height: 160,
                    child: LineChart(_buildCategoryTrendLine(
                      txns, _selectedCategoryTrend!, now, isDark,
                    )),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  LineChartData _buildLineTrendData(
    List<MonthlyDataPoint> exp,
    List<MonthlyDataPoint> inc,
    bool isDark,
  ) {
    final maxExp = exp.isEmpty ? 0.0 : exp.map((e) => e.amount).reduce((a, b) => a > b ? a : b);
    final maxInc = inc.isEmpty ? 0.0 : inc.map((e) => e.amount).reduce((a, b) => a > b ? a : b);
    final maxY = (maxExp > maxInc ? maxExp : maxInc) * 1.15;

    return LineChartData(
      minY: 0,
      maxY: maxY > 0 ? maxY : 100,
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 24,
            getTitlesWidget: (x, _) {
              final idx = x.toInt();
              if (idx >= 0 && idx < exp.length) {
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    DateFormat('MMM').format(DateTime(exp[idx].year, exp[idx].month)),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.darkSecondaryText : AppColors.secondaryText,
                    ),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: exp.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.amount)).toList(),
          isCurved: true,
          curveSmoothness: 0.25,
          preventCurveOverShooting: true,
          color: AppColors.expenseColor(isDark),
          barWidth: 3.5,
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.expenseColor(isDark).withValues(alpha: 0.3),
                AppColors.expenseColor(isDark).withValues(alpha: 0.0),
              ],
            ),
          ),
        ),
        LineChartBarData(
          spots: inc.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.amount)).toList(),
          isCurved: true,
          curveSmoothness: 0.25,
          preventCurveOverShooting: true,
          color: AppColors.incomeColor(isDark),
          barWidth: 3.5,
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.incomeColor(isDark).withValues(alpha: 0.3),
                AppColors.incomeColor(isDark).withValues(alpha: 0.0),
              ],
            ),
          ),
        ),
      ],
    );
  }

  BarChartData _buildNetBarData(List<MonthlyDataPoint> exp, List<MonthlyDataPoint> inc, bool isDark) {
    final nets = List.generate(exp.length, (i) => inc[i].amount - exp[i].amount);
    return BarChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        checkToShowHorizontalLine: (y) => y == 0,
        getDrawingHorizontalLine: (y) => FlLine(
          color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.2),
          strokeWidth: 1.5,
          dashArray: [4, 4],
        ),
      ),
      borderData: FlBorderData(show: false),
      barTouchData: BarTouchData(
        touchTooltipData: BarTouchTooltipData(
          getTooltipItem: (group, groupIndex, rod, rodIndex) {
            final val = rod.toY;
            final dateStr = DateFormat('MMM yyyy').format(DateTime(exp[groupIndex].year, exp[groupIndex].month));
            return BarTooltipItem(
              '$dateStr\n${CurrencyFormatter.formatDelta(val)}',
              TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            );
          },
        ),
      ),
      titlesData: FlTitlesData(
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 24,
            getTitlesWidget: (x, _) {
              final idx = x.toInt();
              if (idx >= 0 && idx < exp.length) {
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    DateFormat('MMM').format(DateTime(exp[idx].year, exp[idx].month)),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.darkSecondaryText : AppColors.secondaryText,
                    ),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
      barGroups: nets.asMap().entries.map((e) => BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(
            toY: e.value,
            color: e.value >= 0 ? AppColors.incomeColor(isDark) : AppColors.expenseColor(isDark),
            width: 16,
            borderRadius: BorderRadius.circular(6),
          ),
        ],
      )).toList(),
    );
  }

  List<PieChartSectionData> _buildDonutSections(
    Map<String, double> spending,
    List<Category> cats,
    bool isDark,
  ) {
    final total = spending.values.fold(0.0, (s, v) => s + v);
    final sorted = spending.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return sorted.asMap().entries.map((entry) {
      final i    = entry.key;
      final e    = entry.value;
      final cat  = cats.firstWhere((c) => c.id == e.key, orElse: () => Category()..colorHex = '#AEB6BF');
      final isTouched = i == _touchedDonutIdx;
      final pct  = total > 0 ? (e.value / total * 100) : 0;

      return PieChartSectionData(
        value: e.value,
        color: Color(int.parse('0xFF${cat.colorHex.replaceAll('#', '')}')),
        radius: isTouched ? 62 : 52,
        title: isTouched ? '${pct.toStringAsFixed(1)}%' : '',
        titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
      );
    }).toList();
  }

  List<Widget> _buildTopCategoriesList(
    Map<String, double> spending,
    List<Category> cats,
    BuildContext context,
    bool isDark,
  ) {
    final total  = spending.values.fold(0.0, (s, v) => s + v);
    final sorted = spending.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top5   = sorted.take(5).toList();

    return top5.map((e) {
      final cat = cats.firstWhere((c) => c.id == e.key, orElse: () => Category()..emoji = '📦' ..name = 'Unknown' ..colorHex = '#AEB6BF' ..id = '' ..type = 'expense');
      final pct = total > 0 ? e.value / total : 0;
      final color = Color(int.parse('0xFF${cat.colorHex.replaceAll('#', '')}'));
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(CategoryIconMapper.getIcon(cat), size: 18, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(child: Text(cat.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14))),
                    Text(CurrencyFormatter.formatRound(e.value), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(value: pct.toDouble(), color: color, backgroundColor: color.withValues(alpha: 0.15), minHeight: 6),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  BarChartData _buildWeeklyBarData(List<WeeklyDataPoint> weekly, bool isDark) {
    return BarChartData(
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 22,
            getTitlesWidget: (x, _) => Text('W${x.toInt() + 1}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          ),
        ),
      ),
      barGroups: weekly.asMap().entries.map((e) => BarChartGroupData(
        x: e.key,
        barsSpace: 4,
        barRods: [
          BarChartRodData(toY: e.value.totalExpense, color: AppColors.expenseColor(isDark), width: 12, borderRadius: BorderRadius.circular(4)),
          BarChartRodData(toY: e.value.totalIncome, color: AppColors.incomeColor(isDark), width: 12, borderRadius: BorderRadius.circular(4)),
        ],
      )).toList(),
    );
  }

  BarChartData _buildDayOfWeekBar(Map<int, double> avgByDay, bool isDark) {
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final maxVal = avgByDay.values.isEmpty ? 1.0 : avgByDay.values.reduce((a, b) => a > b ? a : b);
    return BarChartData(
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 22,
            getTitlesWidget: (x, _) => Text(days[x.toInt()], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ),
      ),
      barGroups: List.generate(7, (i) {
        final wd = i + 1; // 1=Mon..7=Sun
        final val = avgByDay[wd] ?? 0;
        final isMax = val == maxVal && maxVal > 0;
        return BarChartGroupData(
          x: i,
          barRods: [BarChartRodData(
            toY: val,
            color: isMax ? AppColors.accentOrange : AppColors.expenseColor(isDark).withValues(alpha: 0.5),
            width: 18,
            borderRadius: BorderRadius.circular(6),
          )],
        );
      }),
    );
  }

  LineChartData _buildCategoryTrendLine(
    List txns,
    String catId,
    DateTime now,
    bool isDark,
  ) {
    final points = List.generate(12, (i) {
      final d = DateTime(now.year, now.month - (11 - i));
      final val = FinanceCalculator.computeSpendingByCategory(
        txns.cast(), d.month, d.year,
      )[catId] ?? 0.0;
      return FlSpot(i.toDouble(), val);
    });
    return LineChartData(
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: const FlTitlesData(
        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      lineBarsData: [LineChartBarData(
        spots: points,
        isCurved: true,
        color: isDark ? AppColors.darkAccent : AppColors.accent,
        barWidth: 3,
        dotData: const FlDotData(show: true),
        belowBarData: BarAreaData(
          show: true,
          color: AppColors.accentColor(isDark).withValues(alpha: 0.12),
        ),
      )],
    );
  }
}

class _YtdCard extends StatelessWidget {
  const _YtdCard({required this.ytd, required this.isDark});
  final YearToDate ytd;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.darkDivider : AppColors.divider),
      ),
      child: Column(
        children: [
          Row(children: [
            _YtdItem(label: 'Total Income', value: ytd.totalIncome, color: AppColors.incomeColor(isDark)),
            _YtdItem(label: 'Total Expenses', value: ytd.totalExpenses, color: AppColors.expenseColor(isDark)),
          ]),
          const Divider(height: 20),
          Row(children: [
            _YtdItem(label: 'Net Saved', value: ytd.totalSaved, color: AppColors.accentColor(isDark)),
            _YtdItem(
              label: 'Savings Rate',
              value: ytd.savingsRate,
              color: AppColors.accentOrange,
              isPercent: true,
            ),
          ]),
        ],
      ),
    );
  }
}

class _YtdItem extends StatelessWidget {
  const _YtdItem({required this.label, required this.value, required this.color, this.isPercent = false});
  final String label;
  final double value;
  final Color color;
  final bool isPercent;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 4),
          Text(
            isPercent ? '${value.toStringAsFixed(1)}%' : CurrencyFormatter.formatCompact(value),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: color, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _MonthComparisonCard extends StatelessWidget {
  const _MonthComparisonCard({
    required this.comparison, required this.monthA, required this.monthB,
    required this.isDark, required this.onChangedA, required this.onChangedB,
  });
  final MonthComparison comparison;
  final DateTime monthA, monthB;
  final bool isDark;
  final ValueChanged<DateTime> onChangedA, onChangedB;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(children: [
          Expanded(child: _monthDropdown(context, monthA, onChangedA)),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('VS', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
          Expanded(child: _monthDropdown(context, monthB, onChangedB)),
        ]),
        const SizedBox(height: 16),
        Table(
          columnWidths: const {0: FlexColumnWidth(2), 1: FlexColumnWidth(2), 2: FlexColumnWidth(2), 3: FlexColumnWidth(2)},
          children: [
            _tableRow(context, ['', DateFormat('MMM').format(monthA), DateFormat('MMM').format(monthB), 'Δ'], isHeader: true),
            _tableRow(context, ['Income', CurrencyFormatter.formatCompact(comparison.incomeA), CurrencyFormatter.formatCompact(comparison.incomeB), CurrencyFormatter.formatCompact(comparison.incomeDelta)]),
            _tableRow(context, ['Expenses', CurrencyFormatter.formatCompact(comparison.expenseA), CurrencyFormatter.formatCompact(comparison.expenseB), CurrencyFormatter.formatCompact(comparison.expenseDelta)]),
            _tableRow(context, ['Saved', CurrencyFormatter.formatCompact(comparison.savingsA), CurrencyFormatter.formatCompact(comparison.savingsB), CurrencyFormatter.formatCompact(comparison.savingsDelta)]),
            _tableRow(context, ['Rate', '${comparison.savingsRateA.toStringAsFixed(0)}%', '${comparison.savingsRateB.toStringAsFixed(0)}%', '${(comparison.savingsRateB - comparison.savingsRateA).toStringAsFixed(0)}%']),
          ],
        ),
      ],
    );
  }

  Widget _monthDropdown(BuildContext context, DateTime current, ValueChanged<DateTime> onChange) {
    final now = DateTime.now();
    final months = List.generate(24, (i) => DateTime(now.year, now.month - i));
    return DropdownButtonFormField<DateTime>(
      initialValue: months.firstWhere((m) => m.month == current.month && m.year == current.year, orElse: () => months.first),
      isExpanded: true,
      decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
      items: months.map((m) => DropdownMenuItem(
        value: m,
        child: Text(DateFormat('MMM yyyy').format(m), style: const TextStyle(fontSize: 13)),
      )).toList(),
      onChanged: (v) { if (v != null) onChange(v); },
    );
  }

  TableRow _tableRow(BuildContext context, List<String> cells, {bool isHeader = false}) {
    return TableRow(
      decoration: isHeader
          ? BoxDecoration(color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant, borderRadius: BorderRadius.circular(12))
          : null,
      children: cells.map((c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Text(
          c,
          style: isHeader
              ? Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)
              : Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13),
          textAlign: TextAlign.center,
        ),
      )).toList(),
    );
  }
}

class _HeatmapCalendar extends StatelessWidget {
  const _HeatmapCalendar({required this.month, required this.dailySpend, required this.isDark, required this.onDayTap});
  final DateTime month;
  final Map<int, double> dailySpend;
  final bool isDark;
  final ValueChanged<int> onDayTap;

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final firstWeekday = DateTime(month.year, month.month, 1).weekday;
    final maxSpend = dailySpend.values.isEmpty ? 1.0 : dailySpend.values.reduce((a, b) => a > b ? a : b);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6,
      ),
      itemCount: firstWeekday - 1 + daysInMonth,
      itemBuilder: (context, i) {
        if (i < firstWeekday - 1) return const SizedBox.shrink();
        final day = i - (firstWeekday - 1) + 1;
        final spend = dailySpend[day] ?? 0;
        final intensity = maxSpend > 0 ? spend / maxSpend : 0.0;
        final color = isDark
            ? AppColors.darkAccentRed.withValues(alpha: 0.15 + intensity * 0.85)
            : AppColors.accentRed.withValues(alpha: 0.1 + intensity * 0.9);

        return GestureDetector(
          onTap: () => onDayTap(day),
          child: Container(
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
            child: Center(
              child: Text(
                '$day',
                style: TextStyle(
                  fontSize: 12,
                  color: intensity > 0.5 ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                  fontWeight: intensity > 0.5 ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DayTransactionsSheet extends StatelessWidget {
  const _DayTransactionsSheet({required this.txns, required this.cats, required this.day, required this.month});
  final List txns;
  final List<Category> cats;
  final int day;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${DateFormat('d MMMM yyyy').format(DateTime(month.year, month.month, day))} Expenses',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          ...txns.map((t) {
            final cat = cats.firstWhere((c) => c.id == (t as dynamic).categoryId, orElse: () => Category()..emoji = '📦' ..name = 'Unknown' ..id = '' ..colorHex = '#AEB6BF' ..type = 'expense');
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(CategoryIconMapper.getIcon(cat), size: 22),
              title: Text((t as dynamic).note ?? cat.name, style: Theme.of(context).textTheme.titleMedium),
              trailing: Text(CurrencyFormatter.format((t as dynamic).amount), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            );
          }),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _NetSavingsInsightSection extends StatelessWidget {
  const _NetSavingsInsightSection({
    required this.expTrend,
    required this.incTrend,
    required this.isDark,
    required this.chartData,
  });

  final List<MonthlyDataPoint> expTrend;
  final List<MonthlyDataPoint> incTrend;
  final bool isDark;
  final BarChartData chartData;

  @override
  Widget build(BuildContext context) {
    final nets = List.generate(expTrend.length, (i) => incTrend[i].amount - expTrend[i].amount);
    final avgNet = nets.isEmpty ? 0.0 : nets.reduce((a, b) => a + b) / nets.length;

    int bestIdx = 0;
    double bestVal = nets.isEmpty ? 0.0 : nets[0];
    for (int i = 1; i < nets.length; i++) {
      if (nets[i] > bestVal) {
        bestVal = nets[i];
        bestIdx = i;
      }
    }
    final bestMonthName = expTrend.isEmpty ? '' : DateFormat('MMM').format(DateTime(expTrend[bestIdx].year, expTrend[bestIdx].month));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AVG NET / MONTH', style: Theme.of(context).textTheme.labelSmall),
                    const SizedBox(height: 4),
                    Text(
                      CurrencyFormatter.formatDelta(avgNet),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: avgNet >= 0 ? AppColors.incomeColor(isDark) : AppColors.expenseColor(isDark),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('BEST MONTH', style: Theme.of(context).textTheme.labelSmall),
                    const SizedBox(height: 4),
                    Text(
                      bestMonthName.isNotEmpty ? '$bestMonthName (${CurrencyFormatter.formatCompact(bestVal)})' : '—',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.incomeColor(isDark),
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 170,
          child: BarChart(chartData),
        ),
      ],
    );
  }
}
