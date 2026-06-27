import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/category_icon_mapper.dart';
import '../../core/utils/finance_calculator.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/section_header.dart';
import '../../models/budget.dart';
import '../../models/category.dart';
import '../../providers/hive_providers.dart';

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  late DateTime _selectedMonth = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final isDark    = Theme.of(context).brightness == Brightness.dark;
    final cats      = ref.watch(categoriesProvider).valueOrNull ?? [];
    final txns      = ref.watch(transactionsProvider).valueOrNull ?? [];
    final budgets   = ref.watch(budgetsProvider).valueOrNull ?? [];
    final statuses  = ref.watch(budgetStatusesProvider((month: _selectedMonth.month, year: _selectedMonth.year)));
    final now = DateTime.now();
    final accent = isDark ? AppColors.darkAccent : AppColors.accent;

    final avgIncome = (() {
      final totals = List.generate(3, (i) {
        final d = DateTime(now.year, now.month - i);
        return FinanceCalculator.computeMonthlyIncome(txns, d.month, d.year);
      });
      final sum = totals.fold(0.0, (s, v) => s + v);
      final nonZero = totals.where((v) => v > 0).length;
      return nonZero > 0 ? sum / nonZero : 0.0;
    })();
    final suggestion = avgIncome > 0 ? FinanceCalculator.computeFiftyThirtyTwenty(avgIncome) : null;

    final totalBudgeted = statuses.fold(0.0, (s, b) => s + b.effectiveLimit);
    final totalSpent    = statuses.fold(0.0, (s, b) => s + b.spent);

    final prevMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    final prevMonthBudgets = budgets.where((b) => b.month == prevMonth.month && b.year == prevMonth.year).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budget Allocation'),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy_rounded),
            tooltip: 'Copy last month\'s budgets',
            onPressed: prevMonthBudgets.isEmpty ? null : () => _copyLastMonth(prevMonthBudgets, budgets),
          ),
          if (_selectedMonth.month < now.month || _selectedMonth.year < now.year)
            IconButton(
              icon: const Icon(Icons.summarize_rounded),
              tooltip: 'Monthly review',
              onPressed: () => context.go('/home/review/${_selectedMonth.month}/${_selectedMonth.year}'),
            ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Month Navigator
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: isDark ? AppColors.darkDivider : AppColors.divider),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left_rounded),
                      onPressed: () => setState(() {
                        _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
                      }),
                    ),
                    Text(
                      DateFormat('MMMM yyyy').format(_selectedMonth),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right_rounded),
                      onPressed: _selectedMonth.month == now.month && _selectedMonth.year == now.year
                          ? null
                          : () => setState(() {
                                _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
                              }),
                    ),
                  ],
                ),
              ),
            ),

            // 50/30/20 Suggestion Banner
            if (suggestion != null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: GlassCard(
                  glowColor: AppColors.accentPurple,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome_rounded, size: 18, color: AppColors.accentPurple),
                          const SizedBox(width: 8),
                          Text(
                            '50 / 30 / 20 STRATEGY',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.accentPurple,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Based on ${CurrencyFormatter.formatRound(avgIncome)} avg income:',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 14),
                      Row(children: [
                        _SuggestionChip('Needs (50%)', suggestion.needs),
                        const SizedBox(width: 8),
                        _SuggestionChip('Wants (30%)', suggestion.wants),
                        const SizedBox(width: 8),
                        _SuggestionChip('Savings (20%)', suggestion.savings),
                      ]),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => _applySuggestion(suggestion, cats, budgets),
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: const Text('Apply Smart Budgets'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Summary Tiles
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                Expanded(child: _SummaryTile(label: 'Total Limit', amount: totalBudgeted)),
                const SizedBox(width: 10),
                Expanded(child: _SummaryTile(label: 'Spent So Far', amount: totalSpent, isExpense: true)),
                const SizedBox(width: 10),
                Expanded(child: _SummaryTile(label: 'Remaining', amount: totalBudgeted - totalSpent)),
              ]),
            ),
            const SizedBox(height: 24),

            // Budget Cards
            const SectionHeader(title: 'Category Limits'),
            if (statuses.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: EmptyState(
                  emoji: '💰',
                  title: 'No budgets created',
                  subtitle: 'Tap + below to set limits for your spending categories',
                ),
              )
            else
              ...statuses.map((s) => _BudgetCard(
                status: s,
                isDark: isDark,
                onEdit: () => _showEditBudgetSheet(context, s.budget, cats),
              )),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddBudgetSheet(context, cats, budgets),
        icon: const Icon(Icons.add_rounded, size: 24),
        label: const Text('Set Budget Limit', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: accent,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  Future<void> _copyLastMonth(List<Budget> prev, List<Budget> current) async {
    final box = Hive.box<Budget>('budgets');
    const uuid = Uuid();
    int count = 0;
    for (final b in prev) {
      final alreadyExists = current.any(
        (c) => c.categoryId == b.categoryId && c.month == _selectedMonth.month && c.year == _selectedMonth.year,
      );
      if (!alreadyExists) {
        final copy = Budget()
          ..id          = uuid.v4()
          ..categoryId  = b.categoryId
          ..limitAmount = b.limitAmount
          ..month       = _selectedMonth.month
          ..year        = _selectedMonth.year
          ..isRollover  = b.isRollover;
        await box.put(copy.id, copy);
        count++;
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Copied $count budget${count == 1 ? '' : 's'} from last month')),
      );
    }
  }

  Future<void> _applySuggestion(BudgetSuggestion s, List<Category> cats, List<Budget> budgets) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _ApplySuggestionSheet(
        suggestion: s,
        cats: cats,
        selectedMonth: _selectedMonth,
        existingBudgets: budgets,
      ),
    );
  }

  void _showAddBudgetSheet(BuildContext context, List<Category> cats, List<Budget> budgets) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _BudgetFormSheet(
        cats: cats,
        existingBudgets: budgets,
        selectedMonth: _selectedMonth,
      ),
    );
  }

  void _showEditBudgetSheet(BuildContext context, Budget budget, List<Category> cats) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _BudgetFormSheet(
        cats: cats,
        existingBudgets: [],
        selectedMonth: _selectedMonth,
        editing: budget,
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.status, required this.isDark, required this.onEdit});
  final BudgetStatus status;
  final bool isDark;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final s = status;
    final color = s.utilization >= 100
        ? AppColors.expenseColor(isDark)
        : s.utilization >= 70
            ? AppColors.accentOrange
            : AppColors.incomeColor(isDark);

    return GestureDetector(
      onLongPress: onEdit,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        child: Container(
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
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Color(int.parse('0x22${s.category.colorHex.replaceAll('#', '')}')),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(s.category.emoji, style: const TextStyle(fontSize: 22)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.category.name, style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          s.budget.isRollover
                              ? '${CurrencyFormatter.formatRound(s.budget.limitAmount)} + rollover'
                              : '${CurrencyFormatter.formatRound(s.effectiveLimit)} limit',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      s.statusLabel,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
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
                    minHeight: 8,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    '${CurrencyFormatter.formatRound(s.spent)} spent',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  Text(
                    '${s.utilization.toStringAsFixed(0)}%',
                    style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({required this.label, required this.amount, this.isExpense = false});
  final String label;
  final double amount;
  final bool isExpense;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? AppColors.darkDivider : AppColors.divider),
      ),
      child: Column(
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 6),
          Text(
            CurrencyFormatter.formatCompact(amount),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: isExpense ? AppColors.expenseColor(isDark) : null,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip(this.label, this.amount);
  final String label;
  final double amount;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(CurrencyFormatter.formatCompact(amount), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _BudgetFormSheet extends StatefulWidget {
  const _BudgetFormSheet({
    required this.cats,
    required this.existingBudgets,
    required this.selectedMonth,
    this.editing,
  });
  final List<Category> cats;
  final List<Budget> existingBudgets;
  final DateTime selectedMonth;
  final Budget? editing;

  @override
  State<_BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends State<_BudgetFormSheet> {
  String? _catId;
  final _amountCtrl = TextEditingController();
  bool _rollover = false;

  @override
  void initState() {
    super.initState();
    if (widget.editing != null) {
      _catId = widget.editing!.categoryId;
      _amountCtrl.text = widget.editing!.limitAmount.toStringAsFixed(0);
      _rollover = widget.editing!.isRollover;
    }
  }

  @override
  void dispose() { _amountCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final availableCats = widget.editing != null
        ? widget.cats
        : widget.cats.where((c) => (c.type == 'expense' || c.type == 'both') &&
            !widget.existingBudgets.any((b) =>
              b.categoryId == c.id &&
              b.month == widget.selectedMonth.month &&
              b.year == widget.selectedMonth.year)).toList();

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.editing != null ? 'Edit Budget Limit' : 'Set Category Budget',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 20),
          if (widget.editing == null) ...[
            DropdownButtonFormField<String>(
              initialValue: _catId,
              hint: const Text('Select category'),
              items: availableCats.map((c) => DropdownMenuItem(
                value: c.id,
                child: Text('${c.emoji} ${c.name}'),
              )).toList(),
              onChanged: (v) => setState(() => _catId = v),
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(prefixText: '₹ ', labelText: 'Monthly limit'),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Rollover Unused Budget', style: Theme.of(context).textTheme.titleMedium),
                Text(
                  'Unused budget carries forward to next month',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            )),
            Switch(value: _rollover, onChanged: (v) => setState(() => _rollover = v)),
          ]),
          const SizedBox(height: 24),
          Row(children: [
            if (widget.editing != null)
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    HapticFeedback.heavyImpact();
                    await Hive.box<Budget>('budgets').delete(widget.editing!.id);
                    if (context.mounted) Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: const Text('Delete'),
                ),
              ),
            if (widget.editing != null) const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () async {
                  final amount = double.tryParse(_amountCtrl.text);
                  if (amount == null || amount <= 0) return;
                  final catId = widget.editing?.categoryId ?? _catId;
                  if (catId == null) return;

                  final box = Hive.box<Budget>('budgets');
                  const uuid = Uuid();

                  if (widget.editing != null) {
                    widget.editing!
                      ..limitAmount = amount
                      ..isRollover  = _rollover;
                    await widget.editing!.save();
                  } else {
                    final b = Budget()
                      ..id          = uuid.v4()
                      ..categoryId  = catId
                      ..limitAmount = amount
                      ..month       = widget.selectedMonth.month
                      ..year        = widget.selectedMonth.year
                      ..isRollover  = _rollover;
                    await box.put(b.id, b);
                  }
                  HapticFeedback.mediumImpact();
                  if (context.mounted) Navigator.pop(context);
                },
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: const Text('Save Budget'),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class _ApplySuggestionSheet extends StatefulWidget {
  const _ApplySuggestionSheet({
    required this.suggestion, required this.cats,
    required this.selectedMonth, required this.existingBudgets,
  });
  final BudgetSuggestion suggestion;
  final List<Category> cats;
  final DateTime selectedMonth;
  final List<Budget> existingBudgets;

  @override
  State<_ApplySuggestionSheet> createState() => _ApplySuggestionSheetState();
}

class _ApplySuggestionSheetState extends State<_ApplySuggestionSheet> {
  final _controllers = <String, TextEditingController>{};

  final _needsCats  = ['Rent / EMI', 'Food & Dining', 'Transportation', 'Health', 'Utilities'];
  final _wantsCats  = ['Entertainment', 'Shopping', 'Subscriptions', 'Personal Care', 'Gifts'];

  @override
  void initState() {
    super.initState();
    final needsPerCat = widget.suggestion.needs / _needsCats.length;
    final wantsPerCat = widget.suggestion.wants / _wantsCats.length;
    for (final cat in widget.cats) {
      double? def;
      if (_needsCats.contains(cat.name)) def = needsPerCat;
      if (_wantsCats.contains(cat.name)) def = wantsPerCat;
      if (def != null) _controllers[cat.id] = TextEditingController(text: def.toStringAsFixed(0));
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      builder: (context, scroll) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text('Apply 50/30/20 Budgets', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                controller: scroll,
                children: _controllers.entries.map((e) {
                  final cat = widget.cats.firstWhere((c) => c.id == e.key);
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(CategoryIconMapper.getIcon(cat), size: 22),
                    title: Text(cat.name, style: Theme.of(context).textTheme.titleMedium),
                    trailing: SizedBox(
                      width: 120,
                      child: TextField(
                        controller: e.value,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(prefixText: '₹ '),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                final box = Hive.box<Budget>('budgets');
                const uuid = Uuid();
                for (final e in _controllers.entries) {
                  final amount = double.tryParse(e.value.text) ?? 0;
                  if (amount <= 0) continue;
                  final exists = widget.existingBudgets.any(
                    (b) => b.categoryId == e.key && b.month == widget.selectedMonth.month && b.year == widget.selectedMonth.year,
                  );
                  if (!exists) {
                    final b = Budget()
                      ..id = uuid.v4()
                      ..categoryId = e.key
                      ..limitAmount = amount
                      ..month = widget.selectedMonth.month
                      ..year = widget.selectedMonth.year
                      ..isRollover = false;
                    await box.put(b.id, b);
                  }
                }
                if (context.mounted) Navigator.pop(context);
              },
              style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: const Text('Confirm & Save All Budgets'),
            ),
          ],
        ),
      ),
    );
  }
}
