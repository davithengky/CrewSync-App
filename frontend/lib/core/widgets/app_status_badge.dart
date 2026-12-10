import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../utils/formatters.dart';

enum AppBadgeTone { neutral, info, success, warning, danger, primary }

/// Small status pill used for attendance, leave, task, and account states.
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.label,
    this.tone = AppBadgeTone.neutral,
  });

  AppStatusBadge.forStatus(String status, {super.key})
    : label = Formatters.titleCase(status),
      tone = _toneFor(status);

  final String label;
  final AppBadgeTone tone;

  static AppBadgeTone _toneFor(String status) {
    return switch (status.toLowerCase()) {
      'active' ||
      'approved' ||
      'completed' ||
      'present' => AppBadgeTone.success,
      'published' || 'in_progress' || 'corrected' => AppBadgeTone.info,
      'pending' ||
      'submitted' ||
      'revision_requested' ||
      'incomplete' => AppBadgeTone.warning,
      'rejected' || 'cancelled' || 'absent' || 'late' => AppBadgeTone.danger,
      'draft' || 'inactive' || 'todo' => AppBadgeTone.neutral,
      _ => AppBadgeTone.neutral,
    };
  }

  (Color, Color) get _colors => switch (tone) {
    AppBadgeTone.neutral => (const Color(0xFFF1F5F9), AppColors.textSecondary),
    AppBadgeTone.info => (AppColors.infoLight, AppColors.info),
    AppBadgeTone.success => (AppColors.successLight, AppColors.success),
    AppBadgeTone.warning => (AppColors.warningLight, AppColors.warning),
    AppBadgeTone.danger => (AppColors.dangerLight, AppColors.danger),
    AppBadgeTone.primary => (AppColors.primaryLight, AppColors.primaryDark),
  };

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = _colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.badge),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: foreground,
          height: 1.3,
        ),
      ),
    );
  }
}
