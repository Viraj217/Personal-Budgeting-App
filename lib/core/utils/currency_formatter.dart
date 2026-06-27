import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final _full      = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
  static final _noDecimal = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  /// Full format with paise: ₹1,23,456.78
  static String format(double amount) => _full.format(amount);

  /// Rounded, no paise: ₹1,23,456
  static String formatRound(double amount) => _noDecimal.format(amount);

  /// Compact: ₹1.2L, ₹3.4Cr, ₹45K, ₹800
  static String formatCompact(double amount) {
    final abs  = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (abs >= 10000000) return '${sign}₹${(abs / 10000000).toStringAsFixed(1)}Cr';
    if (abs >= 100000)   return '${sign}₹${(abs / 100000).toStringAsFixed(1)}L';
    if (abs >= 1000)     return '${sign}₹${(abs / 1000).toStringAsFixed(1)}K';
    return '${sign}₹${abs.toStringAsFixed(0)}';
  }

  /// Delta with leading sign: +₹500.00 or -₹200.00
  static String formatDelta(double amount) {
    final sign = amount >= 0 ? '+' : '';
    return '$sign${_full.format(amount)}';
  }

  /// Parse a string like "₹1,23,456.78" back to double. Returns 0 on error.
  static double parse(String value) {
    final cleaned = value.replaceAll(RegExp(r'[₹,\s]'), '');
    return double.tryParse(cleaned) ?? 0.0;
  }
}
