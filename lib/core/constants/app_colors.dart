import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Primary Brand Colors ──────────────────────────────────────────
  static const Color primary = Color(0xFF6C63FF);        // Electric violet
  static const Color primaryLight = Color(0xFF9C94FF);
  static const Color primaryDark = Color(0xFF4A43CC);

  // ── Accent Colors ─────────────────────────────────────────────────
  static const Color accent = Color(0xFF00D4FF);          // Cyan electric
  static const Color accentGreen = Color(0xFF00F5A0);     // Neon mint
  static const Color accentOrange = Color(0xFFFF6B35);    // Warm coral
  static const Color accentPink = Color(0xFFFF3CAC);      // Hot pink

  // ── Dark Theme Backgrounds ────────────────────────────────────────
  static const Color bgPrimary = Color(0xFF0A0E1A);       // Deep space
  static const Color bgSecondary = Color(0xFF111827);     // Dark navy
  static const Color bgTertiary = Color(0xFF1A2235);      // Card bg
  static const Color bgCard = Color(0xFF1E2A3F);          // Elevated card
  static const Color bgElevated = Color(0xFF243048);      // Dialogs

  // ── Surface & Borders ─────────────────────────────────────────────
  static const Color surface = Color(0xFF1A2235);
  static const Color surfaceVariant = Color(0xFF243048);
  static const Color border = Color(0xFF2A3650);
  static const Color borderLight = Color(0xFF3A4A65);
  static const Color divider = Color(0xFF1E2D45);

  // ── Text Colors ───────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFFE8EEFF);
  static const Color textSecondary = Color(0xFF8A9BB8);
  static const Color textTertiary = Color(0xFF4A5E80);
  static const Color textDisabled = Color(0xFF2E3F5C);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // ── Status Colors ─────────────────────────────────────────────────
  static const Color success = Color(0xFF00C896);
  static const Color warning = Color(0xFFFFB830);
  static const Color error = Color(0xFFFF4757);
  static const Color info = Color(0xFF00D4FF);

  // ── Document Type Colors ──────────────────────────────────────────
  static const Color docPdf = Color(0xFFFF4757);
  static const Color docDocx = Color(0xFF2E86FF);
  static const Color docImage = Color(0xFF00C896);
  static const Color docNote = Color(0xFFFFB830);
  static const Color docLink = Color(0xFF9C94FF);

  // ── Gradient Definitions ──────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6C63FF), Color(0xFF00D4FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF0A0E1A), Color(0xFF111827)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF1E2A3F), Color(0xFF1A2235)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFF00F5A0), Color(0xFF00D4FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient splashGradient = LinearGradient(
    colors: [Color(0xFF0A0E1A), Color(0xFF0D1526), Color(0xFF111827)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.5, 1.0],
  );

  // ── Glass Effect ──────────────────────────────────────────────────
  static Color glassBackground = Colors.white.withOpacity(0.05);
  static Color glassBorder = Colors.white.withOpacity(0.08);
  static Color glassHighlight = Colors.white.withOpacity(0.03);

  // ── Shadows ───────────────────────────────────────────────────────
  static List<BoxShadow> primaryShadow = [
    BoxShadow(
      color: primary.withOpacity(0.3),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Colors.black.withOpacity(0.4),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> accentShadow = [
    BoxShadow(
      color: accent.withOpacity(0.25),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];
}