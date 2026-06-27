import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/category_icon_mapper.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../models/category.dart';
import '../../../models/preset.dart';
import '../../../providers/hive_providers.dart';

class PresetManagerScreen extends ConsumerWidget {
  const PresetManagerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presets = ref.watch(presetsProvider).valueOrNull ?? [];
    final cats    = ref.watch(categoriesProvider).valueOrNull ?? [];
    final isDark  = Theme.of(context).brightness == Brightness.dark;
    final accent  = isDark ? AppColors.darkAccent : AppColors.accent;

    return Scaffold(
      appBar: AppBar(title: const Text('Quick Shortcuts')),
      body: presets.isEmpty
          ? EmptyState(
              emoji: '⚡',
              title: 'No quick presets',
              subtitle: 'Add shortcuts to log frequent expenses with one tap',
              actionLabel: 'Add Shortcut Preset',
              onAction: () => _showSheet(context, cats),
            )
          : ReorderableListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 120, top: 12),
              onReorder: (oldIndex, newIndex) async {
                if (newIndex > oldIndex) newIndex--;
                final reordered = List<Preset>.from(presets);
                final item = reordered.removeAt(oldIndex);
                reordered.insert(newIndex, item);
                for (int i = 0; i < reordered.length; i++) {
                  reordered[i].sortOrder = i;
                  await reordered[i].save();
                }
              },
              children: presets.asMap().entries.map((entry) {
                final i      = entry.key;
                final preset = entry.value;
                final cat    = cats.firstWhere(
                  (c) => c.id == preset.categoryId,
                  orElse: () => Category()..emoji = '⚠️' ..name = 'Removed' ..id = '' ..colorHex = '#AEB6BF' ..type = 'expense',
                );
                final isRemoved = cat.id.isEmpty;

                return Dismissible(
                  key: Key(preset.id),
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
                  onDismissed: (_) async {
                    await Hive.box<Preset>('presets').delete(preset.id);
                  },
                  child: Padding(
                    key: Key(preset.id),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: isDark ? AppColors.darkDivider : AppColors.divider),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: (isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(CategoryIconMapper.getIcon(cat), size: 20, color: isDark ? AppColors.darkAccent : AppColors.accent),
                        ),
                        title: Text(preset.label, style: Theme.of(context).textTheme.titleMedium),
                        subtitle: Row(
                          children: [
                            Text(
                              CurrencyFormatter.formatRound(preset.amount),
                              style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: (preset.type == 'income'
                                    ? AppColors.incomeColor(isDark)
                                    : AppColors.expenseColor(isDark)).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                preset.type == 'income' ? 'Income' : 'Expense',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: preset.type == 'income' ? AppColors.incomeColor(isDark) : AppColors.expenseColor(isDark),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (isRemoved) ...[
                              const SizedBox(width: 6),
                              Text('⚠️ Category removed', style: TextStyle(
                                color: AppColors.expenseColor(isDark), fontSize: 11, fontWeight: FontWeight.w600,
                              )),
                            ],
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_rounded, size: 20),
                              onPressed: () => _showSheet(context, cats, editing: preset),
                            ),
                            const Icon(Icons.drag_handle_rounded),
                          ],
                        ),
                      ),
                    ),
                  ).animate().fadeIn(delay: (i * 30).ms),
                );
              }).toList(),
            ),
      floatingActionButton: presets.isEmpty ? null : FloatingActionButton.extended(
        onPressed: () => _showSheet(context, cats),
        icon: const Icon(Icons.add_rounded, size: 24),
        label: const Text('Add Shortcut', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: accent,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  void _showSheet(BuildContext context, List<Category> cats, {Preset? editing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _PresetFormSheet(cats: cats, editing: editing),
    );
  }
}

class _PresetFormSheet extends StatefulWidget {
  const _PresetFormSheet({required this.cats, this.editing});
  final List<Category> cats;
  final Preset? editing;

  @override
  State<_PresetFormSheet> createState() => _PresetFormSheetState();
}

class _PresetFormSheetState extends State<_PresetFormSheet> {
  final _labelCtrl  = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl   = TextEditingController();
  String? _catId;
  String _type = 'expense';
  String? _labelError;

  @override
  void initState() {
    super.initState();
    if (widget.editing != null) {
      final p = widget.editing!;
      _labelCtrl.text  = p.label;
      _amountCtrl.text = p.amount > 0 ? p.amount.toStringAsFixed(0) : '';
      _noteCtrl.text   = p.note ?? '';
      _catId = p.categoryId;
      _type  = p.type;
    }
  }

  @override
  void dispose() { _labelCtrl.dispose(); _amountCtrl.dispose(); _noteCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final filteredCats = widget.cats.where((c) => c.type == _type || c.type == 'both').toList();
    if (filteredCats.isNotEmpty && (_catId == null || !filteredCats.any((c) => c.id == _catId))) {
      _catId = filteredCats.first.id;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkAccent : AppColors.accent;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.editing != null ? 'Edit Shortcut Preset' : 'New Shortcut Preset',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 20),

          Row(children: [
            Text('TYPE:', style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.0)),
            const SizedBox(width: 12),
            ChoiceChip(
              label: const Text('Expense'),
              selected: _type == 'expense',
              onSelected: (_) => setState(() {
                _type = 'expense';
                final avail = widget.cats.where((c) => c.type == 'expense' || c.type == 'both').toList();
                _catId = avail.isNotEmpty ? avail.first.id : null;
              }),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Income'),
              selected: _type == 'income',
              onSelected: (_) => setState(() {
                _type = 'income';
                final avail = widget.cats.where((c) => c.type == 'income' || c.type == 'both').toList();
                _catId = avail.isNotEmpty ? avail.first.id : null;
              }),
            ),
          ]),
          const SizedBox(height: 16),

          TextField(
            controller: _labelCtrl,
            decoration: InputDecoration(
              labelText: 'Shortcut Label (e.g. Coffee, Taxi)',
              errorText: _labelError,
            ),
            autofocus: widget.editing == null,
            onChanged: (v) {
              if (_labelError != null && v.trim().isNotEmpty) {
                setState(() => _labelError = null);
              }
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(prefixText: '₹ ', labelText: 'Preset Amount (optional)'),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _catId,
            decoration: const InputDecoration(labelText: 'Category'),
            items: filteredCats.map((c) => DropdownMenuItem(value: c.id, child: Text('${c.emoji} ${c.name}'))).toList(),
            onChanged: (v) => setState(() => _catId = v),
          ),
          const SizedBox(height: 16),
          TextField(controller: _noteCtrl, decoration: const InputDecoration(labelText: 'Default Memo / Note (optional)')),
          const SizedBox(height: 24),

          FilledButton(
            onPressed: () async {
              final label = _labelCtrl.text.trim();
              if (label.isEmpty) {
                setState(() => _labelError = 'Please enter a label for this shortcut');
                return;
              }
              if (_catId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please select or create a category first')),
                );
                return;
              }
              final amount = double.tryParse(_amountCtrl.text) ?? 0;

              final box = Hive.box<Preset>('presets');
              const uuid = Uuid();

              if (widget.editing != null) {
                widget.editing!
                  ..label      = label
                  ..amount     = amount
                  ..categoryId = _catId!
                  ..type       = _type
                  ..note       = _noteCtrl.text.isEmpty ? null : _noteCtrl.text;
                await widget.editing!.save();
              } else {
                final sortOrder = box.values.isEmpty ? 0 : box.values.map((p) => p.sortOrder).reduce((a, b) => a > b ? a : b) + 1;
                final p = Preset()
                  ..id         = uuid.v4()
                  ..label      = label
                  ..amount     = amount
                  ..categoryId = _catId!
                  ..type       = _type
                  ..note       = _noteCtrl.text.isEmpty ? null : _noteCtrl.text
                  ..sortOrder  = sortOrder
                  ..createdAt  = DateTime.now();
                await box.put(p.id, p);
              }
              HapticFeedback.mediumImpact();
              if (context.mounted) Navigator.pop(context);
            },
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
              backgroundColor: accent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: Text(widget.editing != null ? 'Save Shortcut ✓' : 'Create Shortcut ✓', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
