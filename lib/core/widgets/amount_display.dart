import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/currency_formatter.dart';

/// Animated ₹ amount counter with distinct currency symbol styling and spring physics tween.
class AmountDisplay extends StatelessWidget {
  const AmountDisplay({
    super.key,
    required this.amount,
    this.style,
    this.colorOverride,
    this.compact = false,
    this.showSign = false,
  });

  final double amount;
  final TextStyle? style;
  final Color? colorOverride;
  final bool compact;
  final bool showSign;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = colorOverride ??
        (amount >= 0
            ? Theme.of(context).textTheme.displayLarge!.color!
            : AppColors.expenseColor(isDark));

    final effectiveStyle = (style ?? Theme.of(context).textTheme.displayLarge)
        ?.copyWith(color: baseColor);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: amount),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutExpo,
      builder: (context, value, _) {
        String text;
        if (compact) {
          text = CurrencyFormatter.formatCompact(value);
        } else if (showSign) {
          text = CurrencyFormatter.formatDelta(value);
        } else {
          text = CurrencyFormatter.format(value);
        }

        // Parse currency symbol for modern distinct formatting if present
        if (text.contains('₹')) {
          final parts = text.split('₹');
          final prefix = parts[0]; // handles sign like + or -
          final suffix = parts.length > 1 ? parts[1] : '';

          return RichText(
            text: TextSpan(
              style: effectiveStyle,
              children: [
                if (prefix.isNotEmpty) TextSpan(text: prefix),
                TextSpan(
                  text: '₹',
                  style: effectiveStyle?.copyWith(
                    fontSize: (effectiveStyle.fontSize ?? 28) * 0.8,
                    fontWeight: FontWeight.w500,
                    color: baseColor.withValues(alpha: 0.85),
                  ),
                ),
                TextSpan(text: suffix),
              ],
            ),
          );
        }

        return Text(text, style: effectiveStyle);
      },
    );
  }
}
