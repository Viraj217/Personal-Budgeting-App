import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/finance_calculator.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/section_header.dart';
import '../../models/monthly_review.dart';
import '../../providers/hive_providers.dart';
import '../../core/services/pdf_service.dart';

class MonthlyReviewScreen extends ConsumerStatefulWidget {
  const MonthlyReviewScreen({super.key, required this.month, required this.year});
  final int month, year;

  @override
  ConsumerState<MonthlyReviewScreen> createState() => _MonthlyReviewScreenState();
}

class _MonthlyReviewScreenState extends ConsumerState<MonthlyReviewScreen> {
  final _notesCtrl  = TextEditingController();
  Timer? _debounce;
  MonthlyReview? _review;
  bool _generatingPdf = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadReview());
  }

  void _loadReview() {
    final box = Hive.box<MonthlyReview>('reviews');
    final existing = box.values.firstWhere(
      (r) => r.month == widget.month && r.year == widget.year,
      orElse: () => MonthlyReview()..id = '',
    );
    if (existing.id.isNotEmpty) {
      setState(() {
        _review = existing;
        _notesCtrl.text = existing.notes ?? '';
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveNotes(String value) async {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), () async {
      final box = Hive.box<MonthlyReview>('reviews');
      if (_review == null) {
        const uuid = Uuid();
        _review = MonthlyReview()
          ..id        = uuid.v4()
          ..month     = widget.month
          ..year      = widget.year
          ..notes     = value
          ..createdAt = DateTime.now()
          ..updatedAt = DateTime.now();
        await box.put(_review!.id, _review!);
      } else {
        _review!
          ..notes     = value
          ..updatedAt = DateTime.now();
        await _review!.save();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark   = Theme.of(context).brightness == Brightness.dark;
    final txns     = ref.watch(transactionsProvider).valueOrNull ?? [];
    final budgets  = ref.watch(budgetsProvider).valueOrNull ?? [];
    final cats     = ref.watch(categoriesProvider).valueOrNull ?? [];
    final monthName = DateFormat('MMMM yyyy').format(DateTime(widget.year, widget.month));

    final income   = FinanceCalculator.computeMonthlyIncome(txns, widget.month, widget.year);
    final expenses = FinanceCalculator.computeMonthlyExpenses(txns, widget.month, widget.year);
    final net      = FinanceCalculator.computeMonthlyNet(txns, widget.month, widget.year);
    final rate     = FinanceCalculator.computeMonthlySavingsRate(txns, widget.month, widget.year);
    final spending = FinanceCalculator.computeSpendingByCategory(txns, widget.month, widget.year);

    final monthBudgets = budgets.where((b) => b.month == widget.month && b.year == widget.year).toList();
    final onTrack = monthBudgets.where((b) {
      final spent = spending[b.categoryId] ?? 0;
      return FinanceCalculator.computeBudgetUtilization(spent, b.limitAmount) < 100;
    }).length;

    final sorted = spending.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    String? biggestCatName;
    if (sorted.isNotEmpty) {
      final matchIdx = cats.indexWhere((c) => c.id == sorted.first.key);
      if (matchIdx >= 0) biggestCatName = '${cats[matchIdx].emoji} ${cats[matchIdx].name}';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Review: $monthName'),
        actions: [
          IconButton(
            icon: _generatingPdf
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.picture_as_pdf_rounded),
            onPressed: _generatingPdf ? null : () => _exportPdf(txns, budgets, cats),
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

            // Financial Summary Card
            const SectionHeader(title: 'Financial Summary'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GlassCard(
                glowColor: net >= 0 ? AppColors.incomeColor(isDark) : AppColors.expenseColor(isDark),
                child: Column(
                  children: [
                    _ReviewRow(label: 'Total Income Received',  value: CurrencyFormatter.format(income),   color: AppColors.incomeColor(isDark)),
                    const Divider(height: 20),
                    _ReviewRow(label: 'Total Expenses Paid', value: CurrencyFormatter.format(expenses), color: AppColors.expenseColor(isDark)),
                    const Divider(height: 20),
                    _ReviewRow(label: 'Net Saved Amount',      value: CurrencyFormatter.formatDelta(net), color: net >= 0 ? AppColors.incomeColor(isDark) : AppColors.expenseColor(isDark)),
                    const Divider(height: 20),
                    _ReviewRow(label: 'Net Savings Rate',   value: income > 0 ? '${rate.toStringAsFixed(1)}%' : '—'),
                    if (biggestCatName != null) ...[
                      const Divider(height: 20),
                      _ReviewRow(label: 'Top Expense Category', value: biggestCatName),
                    ],
                    if (monthBudgets.isNotEmpty) ...[
                      const Divider(height: 20),
                      _ReviewRow(label: 'Budget Performance', value: '$onTrack / ${monthBudgets.length} targets on track'),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Spending by Category List
            const SectionHeader(title: 'Category Breakdown'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: isDark ? AppColors.darkDivider : AppColors.divider),
                ),
                child: spending.isEmpty
                    ? Text('No spending records for $monthName.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.secondaryText))
                    : Column(
                        children: sorted.take(8).map((e) {
                          final idx = cats.indexWhere((c) => c.id == e.key);
                          if (idx < 0) return const SizedBox.shrink();
                          final cat = cats[idx];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Text(cat.emoji, style: const TextStyle(fontSize: 22)),
                                const SizedBox(width: 12),
                                Expanded(child: Text(cat.name, style: Theme.of(context).textTheme.titleMedium)),
                                Text(CurrencyFormatter.formatRound(e.value), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),
            ),

            const SizedBox(height: 24),

            // Reflection Notes
            const SectionHeader(title: 'Monthly Reflection & Journal'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 6,
                    decoration: InputDecoration(
                      hintText: 'Reflect on your cash flow, unexpected wins, or goals for next month…',
                      alignLabelWithHint: true,
                      fillColor: isDark ? AppColors.darkSurface : AppColors.surface,
                    ),
                    onChanged: _saveNotes,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.cloud_done_rounded, size: 14, color: AppColors.tertiaryText),
                      const SizedBox(width: 6),
                      Text(
                        'Auto-saved locally',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: isDark ? AppColors.darkSecondaryText : AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportPdf(txns, budgets, cats) async {
    setState(() => _generatingPdf = true);
    try {
      final file = await PdfService.generateMonthlyReport(
        month: widget.month,
        year: widget.year,
        transactions: txns,
        budgets: budgets,
        categories: cats,
      );
      await PdfService.share(file);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not generate PDF report — try again')),
        );
      }
    } finally {
      if (mounted) setState(() => _generatingPdf = false);
    }
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.label, required this.value, this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: isDark ? AppColors.darkSecondaryText : AppColors.secondaryText,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
