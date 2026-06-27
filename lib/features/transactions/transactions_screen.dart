import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/category_icon_mapper.dart';
import '../../core/widgets/empty_state.dart';
import '../../models/category.dart';
import '../../models/transaction.dart';
import '../../providers/hive_providers.dart';
import 'add_transaction_sheet.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  String _search = '';
  String _filter = 'all'; // all | income | expense
  String? _catFilter;
  DateTime? _startDate;
  DateTime? _endDate;
  double? _minAmount;
  double? _maxAmount;

  @override
  Widget build(BuildContext context) {
    final isDark    = Theme.of(context).brightness == Brightness.dark;
    final txnsAsync = ref.watch(transactionsProvider);
    final cats      = ref.watch(categoriesProvider).valueOrNull ?? [];
    final accent    = isDark ? AppColors.darkAccent : AppColors.accent;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ledger & Activity'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: _catFilter != null ? accent.withValues(alpha: 0.2) : (isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: Icon(Icons.tune_rounded, size: 20, color: _catFilter != null ? accent : null),
              onPressed: () => _showFilterSheet(context, cats),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(110),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search transactions by note…',
                    prefixIcon: const Icon(Icons.search_rounded, size: 22),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    fillColor: isDark ? AppColors.darkSurface : AppColors.surface,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide(color: isDark ? AppColors.darkDivider : AppColors.divider),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide(color: accent, width: 1.5),
                    ),
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
              ),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    _FilterChip(label: 'All Activity', selected: _filter == 'all', onTap: () => setState(() => _filter = 'all')),
                    const SizedBox(width: 8),
                    _FilterChip(label: 'Income Log', selected: _filter == 'income', onTap: () => setState(() => _filter = 'income')),
                    const SizedBox(width: 8),
                    _FilterChip(label: 'Expenses Only', selected: _filter == 'expense', onTap: () => setState(() => _filter = 'expense')),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
      body: txnsAsync.when(
        data: (allTxns) {
          final filtered = allTxns.where((t) {
            if (_filter != 'all' && t.type != _filter) return false;
            if (_search.isNotEmpty && (t.note?.toLowerCase().contains(_search.toLowerCase()) != true)) return false;
            if (_catFilter != null && !t.isSplit && t.categoryId != _catFilter) return false;
            if (_startDate != null && t.date.isBefore(_startDate!)) return false;
            if (_endDate != null && t.date.isAfter(_endDate!.add(const Duration(days: 1)))) return false;
            if (_minAmount != null && t.amount < _minAmount!) return false;
            if (_maxAmount != null && t.amount > _maxAmount!) return false;
            return true;
          }).toList();

          if (filtered.isEmpty) {
            return const EmptyState(
              emoji: '🔍',
              title: 'No activity matches filter',
              subtitle: 'Try adjusting your search keywords or clear filters',
            );
          }

          final groups = <DateTime, List<Transaction>>{};
          for (final t in filtered) {
            final day = DateTime(t.date.year, t.date.month, t.date.day);
            groups.putIfAbsent(day, () => []).add(t);
          }
          final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));

          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 120),
            physics: const BouncingScrollPhysics(),
            itemCount: days.length,
            itemBuilder: (context, gi) {
              final day  = days[gi];
              final dayTxns = groups[day]!;
              final dayTotal = dayTxns.fold(0.0, (s, t) => t.type == 'expense' ? s - t.amount : s + t.amount);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                    child: Row(
                      children: [
                        Text(
                          _sectionDateLabel(day),
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: isDark ? AppColors.darkSecondaryText : AppColors.secondaryText,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: (dayTotal >= 0 ? AppColors.incomeColor(isDark) : AppColors.expenseColor(isDark)).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            CurrencyFormatter.formatDelta(dayTotal),
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: dayTotal >= 0 ? AppColors.incomeColor(isDark) : AppColors.expenseColor(isDark),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ...dayTxns.asMap().entries.map((entry) {
                    final i = entry.key;
                    final t = entry.value;
                    final cat = t.isSplit
                        ? (Category()..emoji = '🔀' ..name = 'Split' ..id = '' ..colorHex = '#6366F1' ..type = 'expense')
                        : cats.firstWhere(
                            (c) => c.id == t.categoryId,
                            orElse: () => Category()..emoji = '📦' ..name = 'Unknown' ..id = '' ..colorHex = '#AEB6BF' ..type = 'expense',
                          );
                    final isIncome = t.type == 'income';

                    return Dismissible(
                      key: Key(t.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 28),
                        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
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
                            title: const Text('Delete record?'),
                            content: Text('This will permanently erase ${CurrencyFormatter.format(t.amount)} from your log.'),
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
                      onDismissed: (_) async {
                        await Hive.box<Transaction>('transactions').delete(t.id);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkSurface : AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: isDark ? AppColors.darkDivider : AppColors.divider),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            leading: Stack(
                              children: [
                                Container(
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
                                if (t.receiptImagePath != null)
                                  Positioned(
                                    right: 0, bottom: 0,
                                    child: Container(
                                      width: 16, height: 16,
                                      decoration: BoxDecoration(
                                        color: accent,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: isDark ? AppColors.darkSurface : AppColors.surface, width: 2),
                                      ),
                                      child: const Icon(Icons.receipt, size: 9, color: Colors.white),
                                    ),
                                  ),
                              ],
                            ),
                            title: Text(
                              t.note?.isNotEmpty == true ? t.note! : cat.name,
                              style: Theme.of(context).textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              DateFormat('hh:mm a').format(t.date),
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
                        ).animate().fadeIn(delay: (i * 30).ms),
                      ),
                    );
                  }),
                ],
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showAddTransactionSheet(context, type: 'expense'),
        backgroundColor: AppColors.expenseColor(isDark),
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
      ),
    );
  }

  String _sectionDateLabel(DateTime day) {
    final now      = DateTime.now();
    final today    = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    if (day == today)     return 'TODAY';
    if (day == yesterday) return 'YESTERDAY';
    return DateFormat('EEE, d MMM').format(day).toUpperCase();
  }

  void _showFilterSheet(BuildContext context, List<Category> cats) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Filter Activity', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 18),
            Text('CATEGORIES', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: cats.map((cat) => FilterChip(
                avatar: Icon(CategoryIconMapper.getIcon(cat), size: 16),
                label: Text(cat.name),
                selected: _catFilter == cat.id,
                onSelected: (sel) {
                  setState(() => _catFilter = sel ? cat.id : null);
                  Navigator.pop(ctx);
                },
              )).toList(),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () { setState(() { _catFilter = null; _startDate = null; _endDate = null; _minAmount = null; _maxAmount = null; }); Navigator.pop(ctx); },
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    child: const Text('Reset Filters'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkAccent : AppColors.accent;

    return GestureDetector(
      onTap: () { HapticFeedback.selectionClick(); onTap(); },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? accent
              : isDark ? AppColors.darkSurface : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? Colors.transparent : (isDark ? AppColors.darkDivider : AppColors.divider)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
