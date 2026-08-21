// lib/constants/colors.dart
// Refined palette — deep midnight dark, warm emerald accent, rich violet gradient.
// Replaces the old purple (#1A0033) + neon-green clash.

import 'package:flutter/material.dart';

class AppColors {
  // ── Backgrounds ─────────────────────────────────────────────────────────────
  /// Primary background — deep midnight, not flat black, not purple
  static const Color primaryDark    = Color(0xFF0D0F14);
  /// Card / surface layer — slightly lifted from bg
  static const Color cardBackground = Color(0xFF161A22);
  /// Elevated card (modals, drawers)
  static const Color elevated       = Color(0xFF1E2330);
  /// App bar bg
  static const Color appBarBackground = Color(0xFF0D0F14);

  // ── Text ────────────────────────────────────────────────────────────────────
  static const Color textLight = Color(0xFFF0F2FF);   // Near-white, slight blue tint
  static const Color textDark  = Color(0xFF0D0F14);   // On light surfaces

  // ── Primary accent — emerald green (warmer, less neon) ─────────────────────
  static const Color accentGreen  = Color(0xFF00D68F); // Warm emerald
  static const Color accentGlow   = Color(0xFF00FF9E); // Highlight / active state

  // ── Secondary accent — violet ───────────────────────────────────────────────
  static const Color accentViolet = Color(0xFF7C6DFA); // Engine 2 / journey colour
  static const Color accentTeal   = Color(0xFF29C6C1); // Engine 3 / pool colour
  static const Color accentAmber  = Color(0xFFFFB627); // Streak / gamification

  // ── Gamification ────────────────────────────────────────────────────────────
  static const Color xpColor      = Color(0xFF7C6DFA); // XP bar — violet
  static const Color streakColor  = Color(0xFFFF6B35); // Streak flame — orange
  static const Color goldBadge    = Color(0xFFFFD700); // Level gold

  // ── Gradient stops (use as LinearGradient colors) ──────────────────────────
  static const List<Color> heroGradient = [
    Color(0xFF00D68F),
    Color(0xFF0099CC),
  ];
  static const List<Color> engineGradient = [
    Color(0xFF7C6DFA),
    Color(0xFF4ECDC4),
  ];
  static const List<Color> poolGradient = [
    Color(0xFF29C6C1),
    Color(0xFF0099CC),
  ];

  // ── Status ──────────────────────────────────────────────────────────────────
  static const Color errorColor   = Color(0xFFFF5E5E);
  static const Color warningColor = Color(0xFFFFB627);
  static const Color successColor = Color(0xFF00D68F);

  // ── Interactive ─────────────────────────────────────────────────────────────
  static const Color buttonPrimary     = Color(0xFF00D68F);
  static const Color buttonText        = Color(0xFF0D0F14);
  static const Color progressIndicator = Color(0xFF00D68F);
  static const Color iconColor         = Color(0xFFF0F2FF);

  // ── Helpers ─────────────────────────────────────────────────────────────────
  static Color get mutedText   => textLight.withValues(alpha: 0.55);
  static Color get faintAccent => accentGreen.withValues(alpha: 0.15);
  static Color get faintBorder => textLight.withValues(alpha: 0.08);

  // ── Option scale (MCQ: Never→Always) ───────────────────────────────────────
  static const List<Color> frequencyScale = [
    Color(0xFFEF5350), // 1 — Never
    Color(0xFFFF8A65), // 2 — Rarely
    Color(0xFFFFB627), // 3 — Sometimes
    Color(0xFF66BB6A), // 4 — Often
    Color(0xFF00D68F), // 5 — Always
  ];
}