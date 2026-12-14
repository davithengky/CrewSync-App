import 'package:flutter/material.dart';

/// Token warna sesuai UI/UX Specification 2.1.
class AppColors {
  static const primary = Color(0xFF2563EB);
  static const primaryDark = Color(0xFF1D4ED8);
  static const primaryLight = Color(0xFFDBEAFE);
  static const navy = Color(0xFF0F172A);
  static const white = Color(0xFFFFFFFF);

  static const background = Color(0xFFFFF8F0); // Krem hangat
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE5E7EB);
  static const textPrimary = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF64748B);
  static const textMuted = Color(0xFF94A3B8);
  static const neutralLight = Color(0xFFEEF0F3);
  static const softIndigo = Color(0xFFEFF3FF);

  static const success = Color(0xFF16A34A);
  static const successLight = Color(0xFFDCFCE7);
  static const warning = Color(0xFFD97706);
  static const warningLight = Color(0xFFFEF3C7);
  static const danger = Color(0xFFDC2626);
  static const dangerLight = Color(0xFFFEE2E2);
  static const info = Color(0xFF0284C7);
  static const infoLight = Color(0xFFE0F2FE);
}

/// Spacing (kelipatan 4) & radius sesuai spesifikasi 2.3 / 2.4.
class AppSpace {
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 20, xxl = 24, xxxl = 32, huge = 40;
  static const double pageH = 20;
}

class AppRadius {
  static const double button = 16, input = 14, card = 20, cardLg = 26, sheet = 28, dialog = 24, badge = 999;
}
