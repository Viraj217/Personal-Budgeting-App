import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/glass_card.dart';
import '../../models/category.dart';
import '../../models/transaction.dart';
import '../../providers/hive_providers.dart';
import 'add_transaction_sheet.dart';

class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txns = ref.watch(transactionsProvider).valueOrNull ?? [];
    final cats = ref.watch(categoriesProvider).valueOrNull ?? [];

    final t = txns.firstWhere((tx) => tx.id == id, orElse: () => Transaction()..id = '');
    if (t.id.isEmpty) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Transaction record not found')));
    }

    final isIncome = t.type == 'income';
    final accentColor = isIncome ? AppColors.incomeColor(isDark) : AppColors.expenseColor(isDark);
    final cat = t.isSplit
        ? null
        : cats.firstWhere(
            (c) => c.id == t.categoryId,
            orElse: () => Category()..emoji = '📦' ..name = 'Unknown' ..id = '' ..colorHex = '#AEB6BF' ..type = 'expense',
          );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            onPressed: () => showAddTransactionSheet(context, type: t.type, editingId: t.id),
          ),
          IconButton(
            icon: Icon(Icons.delete_forever_rounded, color: AppColors.expenseColor(isDark)),
            onPressed: () => _confirmDelete(context, t),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Amount Hero Glass Card
            GlassCard(
              glowColor: accentColor,
              child: Center(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        t.isSplit ? '🔀' : (cat?.emoji ?? '📦'),
                        style: const TextStyle(fontSize: 48),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '${isIncome ? '+' : '-'}${CurrencyFormatter.format(t.amount)}',
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isIncome ? 'Cash Received' : 'Expense Paid',
                        style: TextStyle(color: accentColor, fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Metadata card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: isDark ? AppColors.darkDivider : AppColors.divider),
              ),
              child: Column(
                children: [
                  _DetailRow(label: 'Date & Time', value: DateFormat('dd MMMM yyyy · hh:mm a').format(t.date)),
                  if (!t.isSplit && cat != null) ...[
                    const Divider(height: 24),
                    _DetailRow(label: 'Category', value: '${cat.emoji} ${cat.name}'),
                  ],
                  if (t.note?.isNotEmpty == true) ...[
                    const Divider(height: 24),
                    _DetailRow(label: 'Note / Memo', value: t.note!),
                  ],
                ],
              ),
            ),

            // Split breakdown
            if (t.isSplit) ...[
              const SizedBox(height: 24),
              Text('SPLIT CATEGORIES', style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.2)),
              const SizedBox(height: 12),
              ...t.splitItems.map((item) {
                final splitCat = cats.firstWhere(
                  (c) => c.id == item.categoryId,
                  orElse: () => Category()..emoji = '📦' ..name = 'Unknown' ..id = '' ..colorHex = '#AEB6BF' ..type = 'expense',
                );
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: isDark ? AppColors.darkDivider : AppColors.divider),
                  ),
                  child: Row(
                    children: [
                      Text(splitCat.emoji, style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(splitCat.name, style: Theme.of(context).textTheme.titleMedium),
                            if (item.note?.isNotEmpty == true)
                              Text(item.note!, style: Theme.of(context).textTheme.labelSmall),
                          ],
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(item.amount),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.expenseColor(isDark),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],

            // Receipt attachment preview
            if (t.receiptImagePath != null) ...[
              const SizedBox(height: 24),
              Text('RECEIPT ATTACHMENT', style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.2)),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.file(
                  File(t.receiptImagePath!),
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 160,
                    color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                    child: const Center(child: Icon(Icons.broken_image_rounded, size: 48)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Transaction t) async {
    final nav = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Delete transaction?'),
        content: Text('Delete ${CurrencyFormatter.format(t.amount)}? This cannot be undone.'),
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

    if (ok) {
      await Hive.box<Transaction>('transactions').delete(t.id);
      nav.pop();
    }
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: isDark ? AppColors.darkSecondaryText : AppColors.secondaryText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
