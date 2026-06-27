import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/category_icon_mapper.dart';
import '../../models/transaction.dart';
import '../../models/split_item.dart';
import '../../models/category.dart';
import '../../providers/hive_providers.dart';

/// Shows the Add/Edit transaction bottom sheet.
Future<void> showAddTransactionSheet(
  BuildContext context, {
  required String type, // 'income' | 'expense'
  String? editingId,
  double? presetAmount,
  String? presetCategoryId,
  String? presetNote,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AddTransactionSheet(
      type: type,
      editingId: editingId,
      presetAmount: presetAmount,
      presetCategoryId: presetCategoryId,
      presetNote: presetNote,
    ),
  );
}

class AddTransactionSheet extends ConsumerStatefulWidget {
  const AddTransactionSheet({
    super.key,
    required this.type,
    this.editingId,
    this.presetAmount,
    this.presetCategoryId,
    this.presetNote,
  });

  final String type;
  final String? editingId;
  final double? presetAmount;
  final String? presetCategoryId;
  final String? presetNote;

  @override
  ConsumerState<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl   = TextEditingController();
  late String _type;
  DateTime _date = DateTime.now();
  String? _categoryId;
  bool _isSplit = false;
  String? _receiptImagePath;
  bool _isLoading = false;

  final _splitItems = <_SplitRowState>[];
  Transaction? _editing;

  @override
  void initState() {
    super.initState();
    _type = widget.type;
    WidgetsBinding.instance.addPostFrameCallback((_) => _initForm());
  }

  void _initForm() {
    if (widget.editingId != null) {
      final box = Hive.box<Transaction>('transactions');
      _editing = box.get(widget.editingId);
      if (_editing != null) {
        _amountCtrl.text = _editing!.amount.toStringAsFixed(2);
        _noteCtrl.text   = _editing!.note ?? '';
        _type            = _editing!.type;
        _date            = _editing!.date;
        _categoryId      = _editing!.isSplit ? null : _editing!.categoryId;
        _isSplit         = _editing!.isSplit;
        _receiptImagePath = _editing!.receiptImagePath;
        if (_isSplit) {
          setState(() {
            for (final item in _editing!.splitItems) {
              _splitItems.add(_SplitRowState(
                categoryId: item.categoryId,
                amount: item.amount,
                note: item.note,
              ));
            }
          });
        }
        setState(() {});
      }
    } else {
      if (widget.presetAmount != null) {
        _amountCtrl.text = widget.presetAmount!.toStringAsFixed(2);
      }
      _categoryId = widget.presetCategoryId;
      _noteCtrl.text = widget.presetNote ?? '';
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_date),
      );
      setState(() {
        _date = DateTime(picked.year, picked.month, picked.day,
            time?.hour ?? _date.hour, time?.minute ?? _date.minute);
      });
    }
  }

  Future<void> _pickReceipt() async {
    final picker = ImagePicker();
    final result = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (result != null) setState(() => _receiptImagePath = result.path);
  }

  String? _validateAmount(String? v) {
    if (v == null || v.isEmpty) return 'Required';
    final n = double.tryParse(v);
    if (n == null || n <= 0) return 'Enter a valid amount';
    return null;
  }

  double get _splitTotal =>
      _splitItems.fold(0.0, (s, item) => s + (double.tryParse(item.amountCtrl.text) ?? 0));

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.parse(_amountCtrl.text);

    if (_isSplit) {
      if (_splitItems.length < 2) {
        _showError('Add at least 2 items to split');
        return;
      }
      final diff = (amount - _splitTotal).abs();
      if (diff > 0.01) {
        _showError('Split amounts must add up to ${CurrencyFormatter.format(amount)}');
        return;
      }
    } else {
      if (_type == 'expense' && _categoryId == null) {
        _showError('Please select a category');
        return;
      }
    }

    setState(() => _isLoading = true);

    final box = Hive.box<Transaction>('transactions');
    const uuid = Uuid();

    final List<SplitItem> splitItemsList = _isSplit
        ? _splitItems.map((s) {
            final item = SplitItem()
              ..categoryId = s.categoryId!
              ..amount     = double.parse(s.amountCtrl.text)
              ..note       = s.noteCtrl.text.isEmpty ? null : s.noteCtrl.text;
            return item;
          }).toList()
        : [];

    if (_editing != null) {
      _editing!
        ..amount           = amount
        ..type             = _type
        ..categoryId       = _isSplit ? '' : (_categoryId ?? '')
        ..date             = _date
        ..note             = _noteCtrl.text.isEmpty ? null : _noteCtrl.text
        ..isSplit          = _isSplit
        ..splitItems       = splitItemsList
        ..receiptImagePath = _receiptImagePath;
      await _editing!.save();
    } else {
      final t = Transaction()
        ..id               = uuid.v4()
        ..amount           = amount
        ..type             = _type
        ..categoryId       = _isSplit ? '' : (_categoryId ?? '')
        ..date             = _date
        ..note             = _noteCtrl.text.isEmpty ? null : _noteCtrl.text
        ..createdAt        = DateTime.now()
        ..isSplit          = _isSplit
        ..splitItems       = splitItemsList
        ..receiptImagePath = _receiptImagePath;
      await box.put(t.id, t);
    }

    if (mounted) {
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop();
      final sign = _type == 'income' ? '+' : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$sign${CurrencyFormatter.format(amount)} ${_editing != null ? 'updated' : 'added'}'),
          action: _editing == null
              ? SnackBarAction(
                  label: 'Undo',
                  onPressed: () async {
                    final last = box.values.lastWhere(
                      (t) => t.date.difference(DateTime.now()).abs().inSeconds < 5,
                      orElse: () => Transaction()..id = '',
                    );
                    if (last.id.isNotEmpty) await box.delete(last.id);
                  },
                )
              : null,
        ),
      );
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final catsAsync = ref.watch(categoriesProvider);
    final presetsAsync = ref.watch(presetsProvider);
    final presets = presetsAsync.valueOrNull ?? [];
    final matchingPresets = presets.where((p) => p.type == _type).toList();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isIncome = _type == 'income';
    final accentColor = isIncome ? AppColors.incomeColor(isDark) : AppColors.expenseColor(isDark);

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      maxChildSize: 0.97,
      minChildSize: 0.5,
      builder: (context, scroll) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Form(
            key: _formKey,
            child: CustomScrollView(
              controller: scroll,
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          margin: const EdgeInsets.only(top: 14),
                          width: 44, height: 5,
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkDivider : AppColors.divider,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                        child: Row(
                          children: [
                            Text(
                              _editing != null ? 'Edit Transaction' : 'New Transaction',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: (isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _TypeChip(
                                    label: 'Expense',
                                    selected: !isIncome,
                                    color: AppColors.expenseColor(isDark),
                                    onTap: () => setState(() { _type = 'expense'; _categoryId = null; }),
                                  ),
                                  _TypeChip(
                                    label: 'Income',
                                    selected: isIncome,
                                    color: AppColors.incomeColor(isDark),
                                    onTap: () => setState(() { _type = 'income'; _categoryId = null; _isSplit = false; }),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Amount Hero Input
                      _FieldLabel('AMOUNT'),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: TextFormField(
                          controller: _amountCtrl,
                          autofocus: _editing == null,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: _validateAmount,
                          enabled: !_isSplit,
                          style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            color: accentColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 42,
                          ),
                          decoration: InputDecoration(
                            prefixText: '₹ ',
                            prefixStyle: TextStyle(color: accentColor, fontSize: 36, fontWeight: FontWeight.w600),
                            fillColor: accentColor.withValues(alpha: 0.06),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Quick Shortcut Presets (if available for current type)
                      if (!_isSplit && matchingPresets.isNotEmpty) ...[
                        _FieldLabel('QUICK SHORTCUTS'),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: matchingPresets.map((preset) {
                              final cat = (catsAsync.valueOrNull ?? []).firstWhere(
                                (c) => c.id == preset.categoryId,
                                orElse: () => Category()..emoji = '⚡' ..name = 'Category',
                              );
                              final isSelected = _categoryId == preset.categoryId &&
                                  (preset.amount <= 0 || _amountCtrl.text == preset.amount.toStringAsFixed(0) || _amountCtrl.text == preset.amount.toStringAsFixed(2));
                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.mediumImpact();
                                  setState(() {
                                    _categoryId = preset.categoryId;
                                    if (preset.amount > 0) {
                                      _amountCtrl.text = preset.amount.toStringAsFixed(0);
                                    }
                                    if (preset.note?.isNotEmpty == true) {
                                      _noteCtrl.text = preset.note!;
                                    }
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isSelected ? accentColor.withValues(alpha: 0.15) : (isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isSelected ? accentColor : (isDark ? AppColors.darkDivider : AppColors.divider),
                                      width: isSelected ? 2.0 : 1.0,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        CategoryIconMapper.getIcon(cat),
                                        size: 16,
                                        color: isSelected ? accentColor : (isDark ? Colors.white70 : Colors.black87),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        preset.label,
                                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                          fontSize: 13,
                                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                          color: isSelected ? accentColor : null,
                                        ),
                                      ),
                                      if (preset.amount > 0) ...[
                                        const SizedBox(width: 6),
                                        Text(
                                          '· ${CurrencyFormatter.formatRound(preset.amount)}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: isSelected ? accentColor : (isDark ? AppColors.darkSecondaryText : AppColors.secondaryText),
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Category Picker
                      if (!isIncome && !_isSplit) ...[
                        _FieldLabel('CATEGORY'),
                        _CategoryPicker(
                          categories: catsAsync.valueOrNull ?? [],
                          selectedId: _categoryId,
                          onSelect: (id) => setState(() => _categoryId = id),
                          type: _type,
                        ),
                        const SizedBox(height: 24),
                      ],

                      // Date Picker
                      _FieldLabel('DATE & TIME'),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: GestureDetector(
                          onTap: _pickDate,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: isDark ? AppColors.darkDivider : AppColors.divider),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.calendar_month_rounded, size: 20,
                                    color: isDark ? AppColors.darkAccent : AppColors.accent),
                                const SizedBox(width: 12),
                                Text(
                                  '${_date.day} ${_monthName(_date.month)} ${_date.year} · '
                                  '${_date.hour.toString().padLeft(2, '0')}:${_date.minute.toString().padLeft(2, '0')}',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                const Spacer(),
                                const Icon(Icons.chevron_right_rounded, size: 20),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Note Input
                      _FieldLabel('NOTE / MEMO'),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: TextFormField(
                          controller: _noteCtrl,
                          decoration: const InputDecoration(hintText: 'What was this for?'),
                          maxLines: 2,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Split Expense Toggle
                      if (!isIncome) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.call_split_rounded, size: 22),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Split Expense', style: Theme.of(context).textTheme.titleMedium),
                                      Text('Divide amount across categories', style: Theme.of(context).textTheme.labelSmall),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: _isSplit,
                                  activeThumbColor: isDark ? AppColors.darkAccent : AppColors.accent,
                                  onChanged: (v) {
                                    setState(() {
                                      _isSplit = v;
                                      if (v && _splitItems.isEmpty) {
                                        _splitItems.add(_SplitRowState());
                                        _splitItems.add(_SplitRowState());
                                      }
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_isSplit) ...[
                          const SizedBox(height: 16),
                          _SplitSection(
                            items: _splitItems,
                            categories: catsAsync.valueOrNull ?? [],
                            total: double.tryParse(_amountCtrl.text) ?? 0,
                            splitTotal: _splitTotal,
                            onChanged: () => setState(() {}),
                          ),
                        ],
                        const SizedBox(height: 24),
                      ],

                      // Receipt Photo Attachment
                      if (!isIncome) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _FieldLabel('ATTACHMENT'),
                              if (_receiptImagePath != null) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: Image.file(
                                    File(_receiptImagePath!),
                                    height: 160,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    TextButton.icon(
                                      onPressed: _pickReceipt,
                                      icon: const Icon(Icons.swap_horiz_rounded),
                                      label: const Text('Replace'),
                                    ),
                                    TextButton.icon(
                                      onPressed: () => setState(() => _receiptImagePath = null),
                                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                                      label: const Text('Remove', style: TextStyle(color: Colors.red)),
                                    ),
                                  ],
                                ),
                              ] else
                                OutlinedButton.icon(
                                  onPressed: _pickReceipt,
                                  icon: const Icon(Icons.camera_alt_outlined),
                                  label: const Text('📷 Upload Receipt Photo'),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(double.infinity, 54),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],

                      // Submit Button
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          24, 8, 24,
                          MediaQuery.of(context).viewInsets.bottom + 24,
                        ),
                        child: AppButton(
                          label: _editing != null
                              ? 'Save Changes ✓'
                              : isIncome ? 'Record Cash Received ✓' : 'Log Expense ✓',
                          style: AppButtonStyle.gradient,
                          isLoading: _isLoading,
                          onPressed: _save,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _monthName(int m) =>
    const ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][m - 1];
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({required this.label, required this.selected, required this.color, required this.onTap});
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () { HapticFeedback.selectionClick(); onTap(); },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Theme.of(context).textTheme.labelMedium?.color,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 24, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.0),
      ),
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({
    required this.categories,
    required this.selectedId,
    required this.onSelect,
    required this.type,
  });

  final List<Category> categories;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final String type;

  @override
  Widget build(BuildContext context) {
    final filtered = categories.where((c) => c.type == type || c.type == 'both').toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: filtered.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final cat = filtered[i];
          final selected = cat.id == selectedId;
          final catColor = Color(int.parse('0xFF${cat.colorHex.replaceAll('#', '')}'));

          return GestureDetector(
            onTap: () { HapticFeedback.selectionClick(); onSelect(cat.id); },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 88,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              decoration: BoxDecoration(
                color: selected
                    ? catColor
                    : (isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: selected ? Colors.white.withValues(alpha: 0.5) : Colors.transparent,
                  width: 1.5,
                ),
                boxShadow: selected
                    ? [BoxShadow(color: catColor.withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4))]
                    : [],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    CategoryIconMapper.getIcon(cat),
                    size: 26,
                    color: selected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cat.name,
                    style: TextStyle(
                      color: selected ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SplitRowState {
  String? categoryId;
  double? amount;
  String? note;
  final amountCtrl = TextEditingController();
  final noteCtrl   = TextEditingController();

  _SplitRowState({this.categoryId, double? amount, this.note}) {
    if (amount != null) amountCtrl.text = amount.toStringAsFixed(2);
    if (note != null)   noteCtrl.text   = note!;
  }

  void dispose() {
    amountCtrl.dispose();
    noteCtrl.dispose();
  }
}

class _SplitSection extends StatelessWidget {
  const _SplitSection({
    required this.items,
    required this.categories,
    required this.total,
    required this.splitTotal,
    required this.onChanged,
  });

  final List<_SplitRowState> items;
  final List<Category> categories;
  final double total;
  final double splitTotal;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final remaining = total - splitTotal;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: remaining.abs() < 0.01
                  ? AppColors.accentGreen.withValues(alpha: 0.12)
                  : AppColors.accentOrange.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Text(
                  '${CurrencyFormatter.format(splitTotal)} of ${CurrencyFormatter.format(total)}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                if (remaining.abs() > 0.01)
                  Text(
                    '${CurrencyFormatter.format(remaining.abs())} ${remaining > 0 ? 'left' : 'over'}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.accentOrange,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...items.asMap().entries.map((entry) {
            final i    = entry.key;
            final item = entry.value;
            final expenseCats = categories.where((c) => c.type == 'expense' || c.type == 'both').toList();

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () async {
                      await _showCategoryPickerDialog(context, expenseCats, (id) {
                        item.categoryId = id;
                        onChanged();
                      });
                    },
                    child: Container(
                      width: 54, height: 54,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: item.categoryId != null
                            ? Text(
                                expenseCats.firstWhere((c) => c.id == item.categoryId,
                                    orElse: () => expenseCats.first).emoji,
                                style: const TextStyle(fontSize: 24),
                              )
                            : const Icon(Icons.add_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: item.amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(prefixText: '₹ '),
                      onChanged: (_) => onChanged(),
                    ),
                  ),
                  if (items.length > 2) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline_rounded, color: Colors.red),
                      onPressed: () {
                        items.removeAt(i);
                        onChanged();
                      },
                    ),
                  ],
                ],
              ),
            );
          }),
          TextButton.icon(
            onPressed: () {
              items.add(_SplitRowState());
              onChanged();
            },
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add another category split'),
          ),
        ],
      ),
    );
  }

  Future<void> _showCategoryPickerDialog(
    BuildContext context,
    List<Category> cats,
    ValueChanged<String> onSelect,
  ) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Select Category'),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemCount: cats.length,
            itemBuilder: (_, i) {
              final cat = cats[i];
              return GestureDetector(
                onTap: () { onSelect(cat.id); Navigator.of(ctx).pop(); },
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(cat.emoji, style: const TextStyle(fontSize: 28)),
                      const SizedBox(height: 4),
                      Text(cat.name, style: const TextStyle(fontSize: 11), textAlign: TextAlign.center, maxLines: 1),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
