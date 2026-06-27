import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/category_icon_mapper.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../models/category.dart';
import '../../../providers/hive_providers.dart';

class CategoryManagerScreen extends ConsumerWidget {
  const CategoryManagerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allCats  = ref.watch(allCategoriesProvider).valueOrNull ?? [];
    final active   = allCats.where((c) => !c.isArchived).toList();
    final archived = allCats.where((c) => c.isArchived).toList();
    final isDark   = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Categories')),
      body: allCats.isEmpty
          ? EmptyState(
              emoji: '🏷️',
              title: 'No categories',
              subtitle: 'Add custom categories to organize your spending',
              actionLabel: 'Add Category',
              onAction: () => _showCategorySheet(context),
            )
          : ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 120),
              children: [
                if (active.isNotEmpty) ...[
                  const _SectionHeader('ACTIVE CATEGORIES'),
                  ...active.asMap().entries.map((entry) {
                    final i   = entry.key;
                    final cat = entry.value;
                    return _CategoryTile(
                      cat: cat,
                      onEdit: () => _showCategorySheet(context, editing: cat),
                      onArchive: () async {
                        cat.isArchived = true;
                        await cat.save();
                      },
                    ).animate().fadeIn(delay: (i * 30).ms);
                  }),
                ],
                if (archived.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: isDark ? AppColors.darkDivider : AppColors.divider),
                      ),
                      child: ExpansionTile(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        title: Text('Archived (${archived.length})', style: Theme.of(context).textTheme.titleMedium),
                        children: archived.map((cat) => _CategoryTile(
                          cat: cat,
                          onEdit: () => _showCategorySheet(context, editing: cat),
                          onArchive: () async {
                            cat.isArchived = false;
                            await cat.save();
                          },
                          isArchived: true,
                        )).toList(),
                      ),
                    ),
                  ),
                ],
              ],
            ),
      floatingActionButton: allCats.isEmpty ? null : FloatingActionButton.extended(
        onPressed: () => _showCategorySheet(context),
        icon: const Icon(Icons.add_rounded, size: 24),
        label: const Text('Add Category', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: isDark ? AppColors.darkAccent : AppColors.accent,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  void _showCategorySheet(BuildContext context, {Category? editing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _CategoryFormSheet(editing: editing),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: isDark ? AppColors.darkSecondaryText : AppColors.secondaryText,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.cat, required this.onEdit, required this.onArchive, this.isArchived = false});
  final Category cat;
  final VoidCallback onEdit, onArchive;
  final bool isArchived;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isDark ? AppColors.darkDivider : AppColors.divider),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
          title: Text(cat.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: isArchived ? (isDark ? AppColors.darkSecondaryText : AppColors.secondaryText) : null,
          )),
          subtitle: Text(cat.type.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (cat.isSystem)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('Built-in', style: Theme.of(context).textTheme.labelSmall),
                ),
              IconButton(
                icon: Icon(isArchived ? Icons.unarchive_rounded : Icons.archive_rounded, size: 20),
                onPressed: onArchive,
              ),
              if (!cat.isSystem)
                IconButton(
                  icon: const Icon(Icons.edit_rounded, size: 20),
                  onPressed: onEdit,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryFormSheet extends StatefulWidget {
  const _CategoryFormSheet({this.editing});
  final Category? editing;

  @override
  State<_CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends State<_CategoryFormSheet> {
  final _nameCtrl = TextEditingController();
  String _emoji   = '📦';
  String _color   = '#6366F1';
  String _type    = 'expense';

  static const _presetEmojis = ['📦', '🍔', '🛍️', '🎬', '💊', '🚗', '✈️', '🏠', '📚', '💡', '💆', '🎁', '📱', '💵', '💸', '🏋️', '🎮', '🐾', '🌿', '💻'];
  static const _colors = ['#FF6B6B', '#4ECDC4', '#45B7D1', '#96CEB4', '#FFEAA7', '#DDA0DD', '#F1948A', '#85C1E9', '#F0B27A', '#2ECC71', '#3498DB', '#9B59B6', '#E74C3C', '#1ABC9C'];

  @override
  void initState() {
    super.initState();
    if (widget.editing != null) {
      final e = widget.editing!;
      _nameCtrl.text = e.name;
      _emoji  = e.emoji;
      _color  = e.colorHex;
      _type   = e.type;
    }
  }

  @override
  void dispose() { _nameCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkAccent : AppColors.accent;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.editing != null ? 'Edit Category' : 'New Category',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 20),

          Text('SELECT EMOJI ICON', style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.0)),
          const SizedBox(height: 10),
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _presetEmojis.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final e = _presetEmojis[i];
                final selected = _emoji == e;
                return GestureDetector(
                  onTap: () => setState(() => _emoji = e),
                  child: Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                      color: selected ? accent.withValues(alpha: 0.15) : (isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: selected ? accent : Colors.transparent, width: 2),
                    ),
                    child: Center(child: Text(e, style: const TextStyle(fontSize: 24))),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Category Name'), autofocus: widget.editing == null),
          const SizedBox(height: 16),

          Row(children: [
            Text('TYPE:', style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.0)),
            const SizedBox(width: 12),
            ChoiceChip(label: const Text('Expense'), selected: _type == 'expense', onSelected: (_) => setState(() => _type = 'expense')),
            const SizedBox(width: 8),
            ChoiceChip(label: const Text('Income'),  selected: _type == 'income',  onSelected: (_) => setState(() => _type = 'income')),
            const SizedBox(width: 8),
            ChoiceChip(label: const Text('Both'),    selected: _type == 'both',    onSelected: (_) => setState(() => _type = 'both')),
          ]),
          const SizedBox(height: 16),

          Text('COLOR BADGE', style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.0)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10, runSpacing: 10,
            children: _colors.map((c) {
              final hex = int.parse('0xFF${c.replaceAll('#', '')}');
              return GestureDetector(
                onTap: () => setState(() => _color = c),
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: Color(hex),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _color == c ? Colors.white : Colors.transparent,
                      width: 3,
                    ),
                  ),
                  child: _color == c ? const Icon(Icons.check_rounded, color: Colors.white, size: 18) : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          FilledButton(
            onPressed: () async {
              final name = _nameCtrl.text.trim();
              if (name.isEmpty) return;

              final box = Hive.box<Category>('categories');
              const uuid = Uuid();

              if (widget.editing != null) {
                widget.editing!
                  ..name     = name
                  ..emoji    = _emoji
                  ..colorHex = _color
                  ..type     = _type;
                await widget.editing!.save();
              } else {
                final c = Category()
                  ..id         = uuid.v4()
                  ..name       = name
                  ..emoji      = _emoji
                  ..colorHex   = _color
                  ..type       = _type
                  ..isSystem   = false
                  ..isArchived = false;
                await box.put(c.id, c);
              }
              HapticFeedback.mediumImpact();
              if (context.mounted) Navigator.pop(context);
            },
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
              backgroundColor: accent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: Text(widget.editing != null ? 'Save Changes ✓' : 'Create Category ✓', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
