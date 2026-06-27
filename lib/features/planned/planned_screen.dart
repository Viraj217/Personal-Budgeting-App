import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/category_icon_mapper.dart';
import '../../core/widgets/empty_state.dart';
import '../../models/category.dart';
import '../../models/planned_expense.dart';
import '../../providers/hive_providers.dart';

class PlannedScreen extends ConsumerWidget {
  const PlannedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark     = Theme.of(context).brightness == Brightness.dark;
    final allPlanned = ref.watch(allPlannedExpensesProvider).valueOrNull ?? [];
    final cats       = ref.watch(categoriesProvider).valueOrNull ?? [];

    final upcoming   = allPlanned.where((p) => !p.isCompleted).toList();
    final completed  = allPlanned.where((p) => p.isCompleted).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Scheduled & Planned Bills')),
      body: allPlanned.isEmpty
          ? EmptyState(
              emoji: '📋',
              title: 'No planned expenses',
              subtitle: 'Plan ahead by scheduling upcoming bills and fixed expenses',
              actionLabel: 'Schedule Expense',
              onAction: () => _showAddSheet(context, cats),
            )
          : ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 120),
              children: [
                if (upcoming.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
                    child: Text('UPCOMING BILLS', style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.2)),
                  ),
                  ...upcoming.asMap().entries.map((entry) {
                    final i = entry.key;
                    final p = entry.value;
                    final daysLeft = p.dueDate.difference(DateTime.now()).inDays;
                    final isOverdue  = daysLeft < 0;
                    final isDueToday = daysLeft == 0;
                    final cat = cats.firstWhere(
                      (c) => c.id == p.categoryId,
                      orElse: () => Category()..emoji = '📦' ..name = '' ..id = '' ..colorHex = '#AEB6BF' ..type = 'expense',
                    );

                    final statusColor = isOverdue ? AppColors.expenseColor(isDark)
                        : isDueToday ? AppColors.accentOrange
                        : AppColors.accentColor(isDark);

                    return Dismissible(
                      key: Key(p.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 28),
                        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.expenseColor(isDark),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(Icons.delete_forever_rounded, color: Colors.white, size: 26),
                      ),
                      confirmDismiss: (_) async {
                        return await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                            title: const Text('Delete scheduled bill?'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                              TextButton(
                                onPressed: () { HapticFeedback.heavyImpact(); Navigator.pop(ctx, true); },
                                style: TextButton.styleFrom(foregroundColor: Colors.red),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        ) ?? false;
                      },
                      onDismissed: (_) => Hive.box<PlannedExpense>('planned').delete(p.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkSurface : AppColors.surface,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: isOverdue ? AppColors.expenseColor(isDark).withValues(alpha: 0.4)
                                  : isDueToday ? AppColors.accentOrange.withValues(alpha: 0.4)
                                  : isDark ? AppColors.darkDivider : AppColors.divider,
                              width: (isOverdue || isDueToday) ? 1.5 : 1.0,
                            ),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: (isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(CategoryIconMapper.getIcon(cat), size: 22, color: AppColors.accentPurple),
                            ),
                            title: Text(p.label, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 6),
                                Row(children: [
                                  Icon(Icons.calendar_month_rounded, size: 14, color: statusColor),
                                  const SizedBox(width: 6),
                                  Text(
                                    DateFormat('d MMM yyyy').format(p.dueDate),
                                    style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      isOverdue ? 'Overdue'
                                          : isDueToday ? 'Due today'
                                          : 'In $daysLeft day${daysLeft == 1 ? '' : 's'}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: statusColor,
                                      ),
                                    ),
                                  ),
                                ]),
                                if (p.note?.isNotEmpty == true) ...[
                                  const SizedBox(height: 4),
                                  Text(p.note!, style: Theme.of(context).textTheme.labelSmall),
                                ],
                              ],
                            ),
                            trailing: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  CurrencyFormatter.formatRound(p.amount),
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: AppColors.accentPurple,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                GestureDetector(
                                  onTap: () async {
                                    HapticFeedback.mediumImpact();
                                    p.isCompleted = true;
                                    await p.save();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: AppColors.incomeColor(isDark).withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      'Mark Paid ✓',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.incomeColor(isDark),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            onTap: () => _showEditSheet(context, p, cats),
                          ),
                        ).animate().fadeIn(delay: (i * 40).ms).slideY(begin: 0.08),
                      ),
                    );
                  }),
                ],

                if (completed.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: isDark ? AppColors.darkDivider : AppColors.divider),
                      ),
                      child: ExpansionTile(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        title: Text('Completed & Paid (${completed.length})', style: Theme.of(context).textTheme.titleMedium),
                        children: completed.map((p) {
                          final cat = cats.firstWhere(
                            (c) => c.id == p.categoryId,
                            orElse: () => Category()..emoji = '📦' ..name = '' ..id = '' ..colorHex = '#AEB6BF' ..type = 'expense',
                          );
                          return ListTile(
                            leading: Icon(CategoryIconMapper.getIcon(cat), size: 20),
                            title: Text(p.label, style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              decoration: TextDecoration.lineThrough,
                              color: isDark ? AppColors.darkSecondaryText : AppColors.secondaryText,
                            )),
                            trailing: Text(CurrencyFormatter.formatRound(p.amount), style: const TextStyle(fontWeight: FontWeight.w600)),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
              ],
            ),
      floatingActionButton: allPlanned.isEmpty ? null : FloatingActionButton.extended(
        onPressed: () => _showAddSheet(context, cats),
        icon: const Icon(Icons.add_rounded, size: 24),
        label: const Text('Schedule Bill', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: AppColors.accentPurple,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  void _showAddSheet(BuildContext context, List<Category> cats) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _PlannedFormSheet(cats: cats),
    );
  }

  void _showEditSheet(BuildContext context, PlannedExpense p, List<Category> cats) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _PlannedFormSheet(cats: cats, editing: p),
    );
  }
}

class _PlannedFormSheet extends StatefulWidget {
  const _PlannedFormSheet({required this.cats, this.editing});
  final List<Category> cats;
  final PlannedExpense? editing;

  @override
  State<_PlannedFormSheet> createState() => _PlannedFormSheetState();
}

class _PlannedFormSheetState extends State<_PlannedFormSheet> {
  final _labelCtrl  = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl   = TextEditingController();
  String? _catId;
  DateTime _dueDate = DateTime.now().add(const Duration(days: 7));

  @override
  void initState() {
    super.initState();
    if (widget.editing != null) {
      final p = widget.editing!;
      _labelCtrl.text  = p.label;
      _amountCtrl.text = p.amount.toStringAsFixed(0);
      _noteCtrl.text   = p.note ?? '';
      _catId    = p.categoryId;
      _dueDate  = p.dueDate;
    }
  }

  @override
  void dispose() {
    _labelCtrl.dispose(); _amountCtrl.dispose(); _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.editing != null ? 'Edit Scheduled Bill' : 'Schedule Bill',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 20),
          TextField(controller: _labelCtrl, decoration: const InputDecoration(labelText: 'Bill label / Name'), autofocus: true),
          const SizedBox(height: 16),
          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(prefixText: '₹ ', labelText: 'Expected Amount'),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _catId,
            decoration: const InputDecoration(labelText: 'Category'),
            items: widget.cats.map((c) => DropdownMenuItem(value: c.id, child: Text('${c.emoji} ${c.name}'))).toList(),
            onChanged: (v) => setState(() => _catId = v),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _dueDate,
                firstDate: DateTime.now().subtract(const Duration(days: 30)),
                lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
              );
              if (picked != null) setState(() => _dueDate = picked);
            },
            child: InputDecorator(
              decoration: const InputDecoration(labelText: 'Due date'),
              child: Text(DateFormat('dd MMMM yyyy').format(_dueDate)),
            ),
          ),
          const SizedBox(height: 16),
          TextField(controller: _noteCtrl, decoration: const InputDecoration(labelText: 'Note (optional)')),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () async {
              final label  = _labelCtrl.text.trim();
              final amount = double.tryParse(_amountCtrl.text);
              if (label.isEmpty || amount == null || amount <= 0 || _catId == null) return;

              final box = Hive.box<PlannedExpense>('planned');
              const uuid = Uuid();

              if (widget.editing != null) {
                widget.editing!
                  ..label      = label
                  ..amount     = amount
                  ..categoryId = _catId!
                  ..dueDate    = _dueDate
                  ..note       = _noteCtrl.text.isEmpty ? null : _noteCtrl.text;
                await widget.editing!.save();
              } else {
                final p = PlannedExpense()
                  ..id         = uuid.v4()
                  ..label      = label
                  ..amount     = amount
                  ..categoryId = _catId!
                  ..dueDate    = _dueDate
                  ..note       = _noteCtrl.text.isEmpty ? null : _noteCtrl.text
                  ..isCompleted = false
                  ..createdAt  = DateTime.now();
                await box.put(p.id, p);
              }
              HapticFeedback.mediumImpact();
              if (context.mounted) Navigator.pop(context);
            },
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
              backgroundColor: AppColors.accentPurple,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: Text(widget.editing != null ? 'Save Changes' : 'Schedule Expense ✓', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
