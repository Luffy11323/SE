// lib/constants/colors.dart
// Refined midnight dark palette matched to the Self Evaluator UI redesign.

import 'package:flutter/material.dart';

class AppColors {
  // ── Backgrounds ─────────────────────────────────────────────────────────────
  /// Deep midnight canvas
  static const Color primaryDark = Color(0xFF0A0D12);
  /// Slightly elevated header/nav bar background
  static const Color navBackground = Color(0xFF0F131A);
  /// Primary card / surface layer
  static const Color cardBackground = Color(0xFF141923);
  /// Elevated card (inputs, inner pills, modals, drawers)
  static const Color elevated = Color(0xFF1B212E);
  /// App bar bg
  static const Color appBarBackground = Color(0xFF0F131A);

  // ── Text ────────────────────────────────────────────────────────────────────
  static const Color textLight = Color(0xFFF2F4F8);
  static const Color textSecondary = Color(0xFF9AA3B2);
  static const Color textDark = Color(0xFF0A0D12);

  // ── Primary accent — emerald green ─────────────────────────────────────────
  static const Color accentGreen = Color(0xFF10D98E);
  static const Color accentGlow = Color(0xFF2AE8A2);

  // ── Secondary accents ──────────────────────────────────────────────────────
  static const Color accentViolet = Color(0xFF8B7EF8); // Journeys / Engine 2
  static const Color accentTeal = Color(0xFF29C6C1);   // Feedback Pool / Engine 3
  static const Color accentAmber = Color(0xFFD4A657);  // Verified verse / gentle streak

  // ── Gamification ────────────────────────────────────────────────────────────
  static const Color xpColor = Color(0xFF8B7EF8);
  static const Color streakColor = Color(0xFFD4A657);
  static const Color goldBadge = Color(0xFFD4A657);

  // ── Gradient stops ─────────────────────────────────────────────────────────
  static const List<Color> heroGradient = [
    Color(0xFF10D98E),
    Color(0xFF00B894),
  ];
  static const List<Color> engineGradient = [
    Color(0xFF8B7EF8),
    Color(0xFF6358E1),
  ];
  static const List<Color> poolGradient = [
    Color(0xFF29C6C1),
    Color(0xFF1CA39F),
  ];

  // ── Status ──────────────────────────────────────────────────────────────────
  static const Color errorColor = Color(0xFFE06C75);
  static const Color warningColor = Color(0xFFD4A657);
  static const Color successColor = Color(0xFF10D98E);

  // ── Interactive ─────────────────────────────────────────────────────────────
  static const Color buttonPrimary = Color(0xFF10D98E);
  static const Color buttonText = Color(0xFF0A0D12);
  static const Color progressIndicator = Color(0xFF10D98E);
  static const Color iconColor = Color(0xFFF2F4F8);

  // ── Helpers ─────────────────────────────────────────────────────────────────
  static Color get mutedText => const Color(0xFF8E97A8);
  static Color get faintAccent => accentGreen.withValues(alpha: 0.14);
  static Color get faintBorder => Colors.white.withValues(alpha: 0.08);
  static Color get cardBorder => Colors.white.withValues(alpha: 0.09);

  // ── Option scale (MCQ: Never→Always) ───────────────────────────────────────
  static const List<Color> frequencyScale = [
    Color(0xFFE06C75), // 1 — Never
    Color(0xFFE8986B), // 2 — Rarely
    Color(0xFFD4A657), // 3 — Sometimes
    Color(0xFF4ECDC4), // 4 — Often
    Color(0xFF10D98E), // 5 — Always
  ];
}
