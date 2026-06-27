import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Next-gen Glassmorphism card component with ambient glow, subtle multi-stop gradient border,
/// and smooth blur.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 24,
    this.color,
    this.gradient,
    this.borderGradient,
    this.glowColor,
  });

  final Widget child;
  final EdgeInsets? padding;
  final double borderRadius;
  final Color? color;
  final Gradient? gradient;
  final Gradient? borderGradient;
  final Color? glowColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultFill = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.82)
        : AppColors.surface.withValues(alpha: 0.88);


    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          if (glowColor != null)
            BoxShadow(
              color: glowColor!.withValues(alpha: isDark ? 0.35 : 0.20),
              blurRadius: 28,
              offset: const Offset(0, 8),
              spreadRadius: -4,
            ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.05),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: padding ?? const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: gradient == null ? (color ?? defaultFill) : null,
              gradient: gradient,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: Colors.transparent, width: 0),
            ),
            child: Stack(
              children: [
                // Inner highlight overlay
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(borderRadius),
                      border: Border.all(
                        color: (isDark ? Colors.white : Colors.black)
                            .withValues(alpha: isDark ? 0.08 : 0.03),
                        width: 1,
                      ),
                    ),
                  ),
                ),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
