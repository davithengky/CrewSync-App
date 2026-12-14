import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Typography sesuai UI/UX Specification 2.2 (Inter).
class AppText {
  static TextStyle _s(double size, FontWeight w, [Color c = AppColors.textPrimary]) =>
      GoogleFonts.inter(fontSize: size, fontWeight: w, color: c, height: 1.35);

  static TextStyle get display => _s(28, FontWeight.w700);
  static TextStyle get h1 => _s(24, FontWeight.w700);
  static TextStyle get h2 => _s(20, FontWeight.w600);
  static TextStyle get h3 => _s(18, FontWeight.w600);
  static TextStyle get bodyLg => _s(16, FontWeight.w400);
  static TextStyle get body => _s(14, FontWeight.w400);
  static TextStyle get bodyMedium => _s(14, FontWeight.w500);
  static TextStyle get bodySemi => _s(14, FontWeight.w600);
  static TextStyle get secondary => _s(14, FontWeight.w400, AppColors.textSecondary);
  static TextStyle get caption => _s(12, FontWeight.w400, AppColors.textSecondary);
  static TextStyle get captionMedium => _s(12, FontWeight.w500, AppColors.textSecondary);
  static TextStyle get muted => _s(12, FontWeight.w400, AppColors.textMuted);
  static TextStyle get button => _s(14, FontWeight.w600, Colors.white);
  static TextStyle get label => _s(13, FontWeight.w600);
}
