import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Light Mode Palette ──────────────────────────────────────
  static const primary        = Color(0xFF0F172A); // Deep Slate
  static const accent         = Color(0xFF4F46E5); // Electric Indigo
  static const accentGreen    = Color(0xFF10B981); // Emerald Green
  static const accentRed      = Color(0xFFF43F5E); // Radiant Rose
  static const accentOrange   = Color(0xFFF59E0B); // Amber Gold
  static const accentPurple   = Color(0xFF8B5CF6); // Bright Violet
  static const background     = Color(0xFFF8FAFC); // Crisp Porcelain
  static const surface        = Color(0xFFFFFFFF); // Pure White
  static const surfaceVariant = Color(0xFFF1F5F9); // Slate Tint Surface
  static const divider        = Color(0xFFE2E8F0); // Subtle Border Divider
  static const secondaryText  = Color(0xFF64748B); // Slate Muted Text
  static const tertiaryText   = Color(0xFF94A3B8); // Dim Slate

  // ── Dark Mode Palette (Cyber-Obsidian & Neon) ───────────────
  static const darkBackground     = Color(0xFF090A10); // Ultra Deep Midnight
  static const darkSurface        = Color(0xFF131625); // Deep Glass Surface
  static const darkSurfaceVariant = Color(0xFF1C2237); // Glass Tint Highlight
  static const darkDivider        = Color(0xFF282E48); // Neon Outline Divider
  static const darkPrimary        = Color(0xFFF8FAFC); // Crisp White Text
  static const darkSecondaryText  = Color(0xFF94A3B8); // Muted Slate Blue Text

  // Dark mode neon variants (Vibrant & Glowing)
  static const darkAccent         = Color(0xFF6366F1); // Glowing Indigo
  static const darkAccentGreen    = Color(0xFF34D399); // Neon Emerald
  static const darkAccentRed      = Color(0xFFFB7185); // Neon Rose
  static const darkAccentOrange   = Color(0xFFFBBF24); // Neon Amber
  static const darkAccentPurple   = Color(0xFFA78BFA); // Neon Violet

  // ── Card & Mesh Gradients ──────────────────────────────────
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF4F46E5),
      Color(0xFF7C3AED),
      Color(0xFF2563EB),
    ],
  );

  static const darkHeroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF3730A3),
      Color(0xFF5B21B6),
      Color(0xFF1E40AF),
    ],
  );

  static const glassBorderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x40FFFFFF),
      Color(0x05FFFFFF),
    ],
  );

  static const darkGlassBorderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x30FFFFFF),
      Color(0x0AFFFFFF),
    ],
  );

  // ── Semantic Helpers ─────────────────────────────────────
  static Color incomeColor(bool dark) => dark ? darkAccentGreen : accentGreen;
  static Color expenseColor(bool dark) => dark ? darkAccentRed : accentRed;
  static Color accentColor(bool dark)  => dark ? darkAccent : accent;
}
