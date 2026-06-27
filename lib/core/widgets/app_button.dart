import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';

enum AppButtonStyle { primary, secondary, destructive, ghost, gradient }

class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = AppButtonStyle.primary,
    this.icon,
    this.isLoading = false,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonStyle style;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> with SingleTickerProviderStateMixin {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color bg;
    Color fg;
    Gradient? gradient;
    List<BoxShadow>? shadows;

    switch (widget.style) {
      case AppButtonStyle.primary:
        bg = AppColors.accentColor(isDark);
        fg = Colors.white;
        shadows = [
          BoxShadow(
            color: bg.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ];
      case AppButtonStyle.gradient:
        bg = Colors.transparent;
        gradient = isDark ? AppColors.darkHeroGradient : AppColors.heroGradient;
        fg = Colors.white;
        shadows = [
          BoxShadow(
            color: (isDark ? AppColors.darkAccent : AppColors.accent).withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ];
      case AppButtonStyle.secondary:
        bg = isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant;
        fg = isDark ? AppColors.darkPrimary : AppColors.primary;
      case AppButtonStyle.destructive:
        bg = AppColors.expenseColor(isDark);
        fg = Colors.white;
        shadows = [
          BoxShadow(
            color: bg.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ];
      case AppButtonStyle.ghost:
        bg = Colors.transparent;
        fg = AppColors.accentColor(isDark);
    }

    Widget content = widget.isLoading
        ? SizedBox(
            width: 22, height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[Icon(widget.icon, size: 20, color: fg), const SizedBox(width: 8)],
              Text(
                widget.label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          );

    if (widget.fullWidth) content = Center(child: content);

    return GestureDetector(
      onTapDown: widget.onPressed == null || widget.isLoading
          ? null
          : (_) => setState(() => _isPressed = true),
      onTapUp: widget.onPressed == null || widget.isLoading
          ? null
          : (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: widget.onPressed == null || widget.isLoading
          ? null
          : () {
              HapticFeedback.lightImpact();
              widget.onPressed!();
            },
      child: AnimatedScale(
        scale: _isPressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: widget.fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            color: gradient == null ? bg : null,
            gradient: gradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: _isPressed ? [] : shadows,
          ),
          child: content,
        ),
      ),
    );
  }
}
