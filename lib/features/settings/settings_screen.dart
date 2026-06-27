import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/pdf_service.dart';
import '../../models/transaction.dart';
import '../../models/category.dart';
import '../../providers/hive_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String? _appVersion;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _appVersion = info.version);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final prefs  = ref.watch(prefsProvider).valueOrNull;
    final txns   = ref.watch(transactionsProvider).valueOrNull ?? [];
    final cats   = ref.watch(categoriesProvider).valueOrNull ?? [];
    final budgets = ref.watch(budgetsProvider).valueOrNull ?? [];

    final userName  = prefs?.userName ?? '';
    final darkMode  = prefs?.darkMode ?? 'system';
    final appLock   = prefs?.appLockEnabled ?? false;
    final weekMon   = prefs?.weekStartsMonday ?? false;
    final accent    = isDark ? AppColors.darkAccent : AppColors.accent;

    return Scaffold(
      appBar: AppBar(title: const Text('Preferences & Settings')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 120),
        children: [
          // Profile Header Tile
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: isDark ? AppColors.darkDivider : AppColors.divider),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(
                      gradient: isDark ? AppColors.darkHeroGradient : AppColors.heroGradient,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ACCOUNT OWNER', style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.0)),
                        const SizedBox(height: 2),
                        Text(
                          userName.isNotEmpty ? userName : 'Set display name',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.edit_rounded, size: 20, color: accent),
                    onPressed: () => _editName(context, userName),
                  ),
                ],
              ),
            ),
          ),

          // Security & Protection
          _SectionLabel('SECURITY & LOCK'),
          _SettingsGroup([
            SwitchListTile(
              secondary: const Icon(Icons.security_rounded),
              title: const Text('App Lock Overlay'),
              subtitle: const Text('Require biometric / PIN on app launch'),
              value: appLock,
              activeThumbColor: accent,
              onChanged: (val) async {
                if (val) {
                  final ok = await AuthService.authenticate();
                  if (!ok) return;
                }
                await setAppLockEnabled(val);
                HapticFeedback.selectionClick();
              },
            ),
          ]),

          // Appearance & Preferences
          _SectionLabel('APPEARANCE & LOCALE'),
          _SettingsGroup([
            ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: const Text('App Theme'),
              trailing: DropdownButton<String>(
                value: darkMode,
                underline: const SizedBox.shrink(),
                borderRadius: BorderRadius.circular(16),
                items: const [
                  DropdownMenuItem(value: 'system', child: Text('System Standard')),
                  DropdownMenuItem(value: 'light',  child: Text('Crisp Light')),
                  DropdownMenuItem(value: 'dark',   child: Text('Midnight Dark')),
                ],
                onChanged: (v) async { if (v != null) await setDarkMode(v); HapticFeedback.selectionClick(); },
              ),
            ),
            const Divider(height: 1, indent: 54),
            SwitchListTile(
              secondary: const Icon(Icons.calendar_month_rounded),
              title: const Text('Start week on Monday'),
              value: weekMon,
              activeThumbColor: accent,
              onChanged: (v) async { await setWeekStartsMonday(v); HapticFeedback.selectionClick(); },
            ),
          ]),

          // Setup & Configurations
          _SectionLabel('MANAGEMENT'),
          _SettingsGroup([
            ListTile(
              leading: const Icon(Icons.category_outlined),
              title: const Text('Manage Categories'),
              subtitle: const Text('Add custom emojis and color groups'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.go('/home/settings/categories'),
            ),
            const Divider(height: 1, indent: 54),
            ListTile(
              leading: const Icon(Icons.bolt_rounded),
              title: const Text('Quick-Add Shortcuts'),
              subtitle: const Text('Customize 1-tap logging presets'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.go('/home/settings/presets'),
            ),
          ]),

          // Data Export & Reports
          _SectionLabel('REPORTS & DATA EXPORT'),
          _SettingsGroup([
            ListTile(
              leading: const Icon(Icons.ios_share_rounded),
              title: const Text('Export Ledger to CSV'),
              subtitle: const Text('Download raw transaction spreadsheet'),
              onTap: () => _exportCsv(txns, cats),
            ),
            const Divider(height: 1, indent: 54),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_rounded),
              title: const Text('Export Monthly PDF Report'),
              subtitle: const Text('Printable summary with category breakdown'),
              onTap: () => _exportPdfMonthPicker(context, txns, budgets, cats),
            ),
          ]),

          // Danger Zone
          _SectionLabel('DANGER ZONE'),
          _SettingsGroup([
            ListTile(
              leading: Icon(Icons.delete_forever_rounded, color: AppColors.expenseColor(isDark)),
              title: Text('Reset & Clear All Local Data', style: TextStyle(color: AppColors.expenseColor(isDark), fontWeight: FontWeight.w700)),
              subtitle: const Text('Permanently erases transactions, budgets & settings'),
              onTap: () => _confirmClearAll(context),
            ),
          ]),

          // About & Info
          _SectionLabel('ABOUT APP'),
          _SettingsGroup([
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('App Version'),
              trailing: Text(_appVersion ?? '1.0.0', style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
            const Divider(height: 1, indent: 54),
            const ListTile(
              leading: Text('🇮🇳', style: TextStyle(fontSize: 20)),
              title: Text('Crafted for Personal Cash Budgeting'),
            ),
          ]),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Future<void> _editName(BuildContext context, String current) async {
    final ctrl = TextEditingController(text: current);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Edit Account Name'),
        content: TextField(controller: ctrl, autofocus: true, textCapitalization: TextCapitalization.words),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              if (ctrl.text.trim().isNotEmpty) await setUserName(ctrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  Future<void> _exportCsv(List<Transaction> txns, List<Category> cats) async {
    final buf = StringBuffer('Date,Time,Type,Category,Amount,Note,TransactionID\n');
    for (final t in txns..sort((a, b) => b.date.compareTo(a.date))) {
      final dateStr = DateFormat('dd/MM/yyyy').format(t.date);
      final timeStr = DateFormat('HH:mm').format(t.date);
      final sign    = t.type == 'income' ? 1 : -1;

      if (t.isSplit) {
        for (final item in t.splitItems) {
          final cat = cats.firstWhere((c) => c.id == item.categoryId, orElse: () => Category()..name = 'Unknown');
          buf.writeln('"$dateStr","$timeStr","expense","${cat.name}","${(item.amount * sign).toStringAsFixed(2)}","${item.note ?? t.note ?? ''}","${t.id}"');
        }
      } else {
        final cat = cats.firstWhere((c) => c.id == t.categoryId, orElse: () => Category()..name = 'Unknown');
        buf.writeln('"$dateStr","$timeStr","${t.type}","${cat.name}","${(t.amount * sign).toStringAsFixed(2)}","${t.note ?? ''}","${t.id}"');
      }
    }

    final dir   = await Directory.systemTemp.createTemp('budget_export');
    final file  = File('${dir.path}/budget_export.csv');
    await file.writeAsString(buf.toString());
    await Share.shareXFiles([XFile(file.path)], subject: 'Budget Ledger Export');
  }

  Future<void> _exportPdfMonthPicker(BuildContext context, txns, budgets, cats) async {
    final now = DateTime.now();
    DateTime selected = DateTime(now.year, now.month);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Select Month for Report'),
        content: SizedBox(
          height: 220,
          width: 280,
          child: ListView.builder(
            itemCount: 24,
            itemBuilder: (_, i) {
              final d = DateTime(now.year, now.month - i);
              return ListTile(
                title: Text(DateFormat('MMMM yyyy').format(d)),
                onTap: () { selected = d; Navigator.pop(ctx, true); },
              );
            },
          ),
        ),
      ),
    ) ?? false;

    if (!ok) return;

    try {
      final file = await PdfService.generateMonthlyReport(
        month: selected.month, year: selected.year,
        transactions: txns, budgets: budgets, categories: cats,
      );
      await PdfService.share(file);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not generate PDF report — try again')),
        );
      }
    }
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final ctrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Clear all data?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('This will permanently delete ALL transactions, budgets, categories, and settings. Type DELETE MY DATA to confirm.'),
            const SizedBox(height: 16),
            TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'DELETE MY DATA')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (ctrl.text == 'DELETE MY DATA') {
                HapticFeedback.heavyImpact();
                Navigator.pop(ctx, true);
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    ) ?? false;
    ctrl.dispose();

    if (confirmed) {
      await Hive.box<Transaction>('transactions').clear();
      await Hive.box('budgets').clear();
      await Hive.box<Category>('categories').clear();
      await Hive.box('presets').clear();
      await Hive.box('planned').clear();
      await Hive.box('reviews').clear();
      await Hive.box('prefs').clear();
      await _seedAfterClear();
    }
  }

  Future<void> _seedAfterClear() async {
    await setOnboardingDone(false);
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup(this.children);
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: isDark ? AppColors.darkDivider : AppColors.divider),
        ),
        child: Column(children: children),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 6),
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
