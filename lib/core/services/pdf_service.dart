import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../models/transaction.dart';
import '../../models/budget.dart';
import '../../models/category.dart';
import '../utils/finance_calculator.dart';
import '../utils/currency_formatter.dart';

class PdfService {
  PdfService._();

  static Future<File> generateMonthlyReport({
    required int month,
    required int year,
    required List<Transaction> transactions,
    required List<Budget> budgets,
    required List<Category> categories,
  }) async {
    final pdf       = pw.Document();
    final monthName = DateFormat('MMMM yyyy').format(DateTime(year, month));

    // All values from FinanceCalculator — no inline math
    final income     = FinanceCalculator.computeMonthlyIncome(transactions, month, year);
    final expenses   = FinanceCalculator.computeMonthlyExpenses(transactions, month, year);
    final net        = FinanceCalculator.computeMonthlyNet(transactions, month, year);
    final rate       = FinanceCalculator.computeMonthlySavingsRate(transactions, month, year);
    final byCategory = FinanceCalculator.computeSpendingByCategory(transactions, month, year);

    final monthTxns = transactions
        .where((t) => t.date.month == month && t.date.year == year)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    pw.Widget _sectionTitle(String text) => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8, top: 16),
      child: pw.Text(text, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (ctx) => [
          // ── Header ──────────────────────────────────────
          pw.Text(
            'Budget Report — $monthName',
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Generated ${DateFormat('dd MMM yyyy').format(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
          ),
          pw.SizedBox(height: 20),

          // ── Summary ─────────────────────────────────────
          _sectionTitle('Summary'),
          pw.Table.fromTextArray(
            headers: ['', 'Amount'],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            cellAlignments: {0: pw.Alignment.centerLeft, 1: pw.Alignment.centerRight},
            data: [
              ['Total Income',   CurrencyFormatter.format(income)],
              ['Total Expenses', CurrencyFormatter.format(expenses)],
              ['Net Saved',      CurrencyFormatter.format(net)],
              ['Savings Rate',   income > 0 ? '${rate.toStringAsFixed(1)}%' : '—'],
            ],
          ),
          pw.SizedBox(height: 16),

          // ── Spending by category ─────────────────────────
          _sectionTitle('Spending by Category'),
          pw.Table.fromTextArray(
            headers: ['Category', 'Spent', 'Budget', 'Status'],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            data: byCategory.entries.map((e) {
              final cat = categories.firstWhere(
                (c) => c.id == e.key,
                orElse: () => Category()..name = 'Unknown'..emoji = '📦',
              );
              final budget = budgets.firstWhere(
                (b) => b.categoryId == e.key && b.month == month && b.year == year,
                orElse: () => Budget()..limitAmount = 0,
              );
              final util = FinanceCalculator.computeBudgetUtilization(e.value, budget.limitAmount);
              return [
                '${cat.emoji} ${cat.name}',
                CurrencyFormatter.format(e.value),
                budget.limitAmount > 0 ? CurrencyFormatter.format(budget.limitAmount) : 'No limit',
                budget.limitAmount > 0 ? FinanceCalculator.budgetStatusLabel(util) : '—',
              ];
            }).toList(),
          ),
          pw.SizedBox(height: 16),

          // ── Transaction list ─────────────────────────────
          _sectionTitle('All Transactions (${monthTxns.length})'),
          pw.Table.fromTextArray(
            headers: ['Date', 'Type', 'Category', 'Amount', 'Note'],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            data: monthTxns.map((t) {
              final catName = t.isSplit ? 'Split'
                : categories.firstWhere(
                    (c) => c.id == t.categoryId,
                    orElse: () => Category()..name = 'Unknown',
                  ).name;
              return [
                DateFormat('dd MMM').format(t.date),
                t.type == 'income' ? 'Income' : 'Expense',
                catName,
                (t.type == 'income' ? '+' : '-') + CurrencyFormatter.format(t.amount),
                t.note ?? '',
              ];
            }).toList(),
          ),
        ],
      ),
    );

    final dir  = await getTemporaryDirectory();
    final file = File('${dir.path}/budget_${monthName.replaceAll(' ', '_')}.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  /// Share the generated PDF via native Android share sheet.
  static Future<void> share(File file) async {
    await Printing.sharePdf(
      bytes: await file.readAsBytes(),
      filename: file.path.split('/').last,
    );
  }
}
