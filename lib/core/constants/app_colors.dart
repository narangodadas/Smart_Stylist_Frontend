// core/constants/app_colors.dart
import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Brand Core ──────────────────────────────────────────────────────────────
  static const Color primary        = Color(0xFF2E7D7A); // Deep Teal
  static const Color primaryLight   = Color(0xFF3DA3A0); // Soft Teal
  static const Color primaryDark    = Color(0xFF1F5956); // Dark Teal
  static const Color primarySurface = Color(0xFFE8F4F3); // Teal tint surface

  // ── Accent ──────────────────────────────────────────────────────────────────
  static const Color gold    = Color(0xFFC9A227); // Subtle Gold
  static const Color coral   = Color(0xFFFF6F61); // Coral (error / highlight)
  static const Color mint    = Color(0xFF8ECFC9); // Soft Mint
  static const Color cyan    = Color(0xFF5BB8B4); // Muted Cyan

  // ── Neutral Palette ─────────────────────────────────────────────────────────
  static const Color background     = Color(0xFFF5F7F6); // Light neutral
  static const Color surface        = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF0F4F3);
  static const Color border         = Color(0xFFDDE4E3);
  static const Color borderFocus    = Color(0xFF2E7D7A);

  // ── Text (Light Mode) ────────────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF1F1F1F);
  static const Color textSecondary = Color(0xFF5A6A69);
  static const Color textHint      = Color(0xFF9AAEAC);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // ── Dark Mode ────────────────────────────────────────────────────────────────
  static const Color darkBackground     = Color(0xFF121212);
  static const Color darkSurface        = Color(0xFF1E2726);
  static const Color darkSurfaceVariant = Color(0xFF263130);
  static const Color darkBorder         = Color(0xFF2E3D3C);
  static const Color darkTextPrimary    = Color(0xFFEDEDED);
  static const Color darkTextSecondary  = Color(0xFFA0B4B2);

  // ── Semantic ─────────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF2E7D7A);
  static const Color error   = Color(0xFFCF3636);
  static const Color warning = Color(0xFFC9A227);
  static const Color info    = Color(0xFF4A90D9);

  // ── Notifications (distinct from primary button teal) ────────────────────────
  static const Color notification = Color(0xFF37474F);

  // ── Shadows ──────────────────────────────────────────────────────────────────
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: const Color(0xFF2E7D7A).withOpacity(0.08),
      blurRadius: 24,
      offset: const Offset(0, 8),
      spreadRadius: 0,
    ),
    BoxShadow(
      color: Colors.black.withOpacity(0.04),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> get buttonShadow => [
    BoxShadow(
      color: const Color(0xFF2E7D7A).withOpacity(0.35),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> get subtleShadow => [
    BoxShadow(
      color: Colors.black.withOpacity(0.06),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  // ── Gradients ────────────────────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2E7D7A), Color(0xFF1F5956)],
  );

  static const LinearGradient surfaceGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFF5F7F6)],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2E7D7A), Color(0xFF3DA3A0), Color(0xFF1F5956)],
    stops: [0.0, 0.5, 1.0],
  );
}