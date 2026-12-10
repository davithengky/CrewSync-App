import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_error_state.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../../../shared/widgets/app_layout_shell.dart';
import '../../models/dashboard_models.dart';
import '../providers/owner_dashboard_provider.dart';
import '../widgets/dashboard_widgets.dart';

class OwnerDashboardPage extends ConsumerWidget {
  const OwnerDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(ownerDashboardProvider);

    return AppLayoutShell(
      title: 'Dashboard Owner',
      showBottomNav: true,
      child: dashboardAsync.when(
        loading: () => const Center(child: AppLoading()),
        error: (error, stack) => _buildErrorState(context, ref, error),
        data: (data) => _buildDashboard(context, data),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, WidgetRef ref, Object error) {
    return AppErrorState(
      message: 'Gagal memuat dashboard',
      onRetry: () => ref.refresh(ownerDashboardProvider),
    );
  }

  Widget _buildDashboard(BuildContext context, OwnerDashboardData data) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header dengan greeting dan tanggal
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selamat pagi, Owner',
                  style: AppTextStyles.headingTwo.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _formatDate(DateTime.now()),
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Summary cards (2 columns)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DashboardSummaryCard(
                        label: 'Total Karyawan',
                        value: data.totalEmployees.toString(),
                        icon: Icons.people_outlined,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: DashboardSummaryCard(
                        label: 'Hadir Hari Ini',
                        value: data.presentToday.toString(),
                        icon: Icons.check_circle_outlined,
                        iconColor: AppColors.success,
                        backgroundColor: const Color(0xFFDCFCE7),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: DashboardSummaryCard(
                        label: 'Terlambat',
                        value: data.lateToday.toString(),
                        icon: Icons.schedule_outlined,
                        iconColor: AppColors.warning,
                        backgroundColor: const Color(0xFFFEF3C7),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: DashboardSummaryCard(
                        label: 'Tugas Aktif',
                        value: data.activeTasks.toString(),
                        icon: Icons.assignment_outlined,
                        iconColor: const Color(0xFF0284C7),
                        backgroundColor: const Color(0xFFE0F2FE),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xl),

          // Attendance Overview
          DashboardSectionHeader(title: 'Ringkasan Absensi'),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: _buildAttendanceOverview(data.attendanceOverview),
          ),

          const SizedBox(height: AppSpacing.xl),

          // Department Summary
          DashboardSectionHeader(title: 'Ringkasan Departemen'),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: _buildDepartmentSummary(data.departmentSummary),
          ),

          const SizedBox(height: AppSpacing.xl),

          // Recent Activities
          DashboardSectionHeader(title: 'Aktivitas Terbaru'),
          const SizedBox(height: AppSpacing.md),
          if (data.recentActivities.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Text(
                'Tidak ada aktivitas terbaru',
                style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
              ),
            )
          else
            Column(
              children: data.recentActivities
                  .map(
                    (activity) => ActivityListItem(
                      title: activity.title,
                      description: activity.description,
                      timestamp: activity.timestamp,
                      icon: _getActivityIcon(activity.type),
                      iconBackgroundColor: _getActivityColor(activity.type),
                    ),
                  )
                  .toList(),
            ),

          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildAttendanceOverview(AttendanceOverviewData data) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          _buildAttendanceRow('Hadir', data.present, AppColors.success),
          Divider(color: AppColors.border, height: AppSpacing.lg),
          _buildAttendanceRow('Terlambat', data.late, AppColors.warning),
          Divider(color: AppColors.border, height: AppSpacing.lg),
          _buildAttendanceRow('Tanpa Izin', data.absent, AppColors.error),
          Divider(color: AppColors.border, height: AppSpacing.lg),
          _buildAttendanceRow('Tidak Lengkap', data.incomplete, AppColors.info),
        ],
      ),
    );
  }

  Widget _buildAttendanceRow(String label, int count, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Text(label, style: AppTextStyles.body),
          ],
        ),
        Text(
          count.toString(),
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildDepartmentSummary(List<DepartmentSummaryItem> items) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: List.generate(
          items.length,
          (index) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        items[index].name,
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${items[index].employeeCount} orang',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (index < items.length - 1)
                Divider(
                  color: AppColors.border,
                  height: 1,
                  indent: AppSpacing.md,
                  endIndent: AppSpacing.md,
                ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getActivityIcon(String type) {
    return switch (type) {
      'employee' => Icons.person_add_outlined,
      'leave' => Icons.event_busy_outlined,
      'schedule' => Icons.calendar_month_outlined,
      'task' => Icons.assignment_outlined,
      _ => Icons.info_outlined,
    };
  }

  Color _getActivityColor(String type) {
    return switch (type) {
      'employee' => const Color(0xFFDCFCE7),
      'leave' => const Color(0xFFFEF3C7),
      'schedule' => const Color(0xFFE0F2FE),
      'task' => const Color(0xFFF3E8FF),
      _ => AppColors.primaryLight,
    };
  }

  String _formatDate(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

    final dayName = days[date.weekday - 1];
    final monthName = months[date.month - 1];

    return '$dayName, ${date.day} $monthName ${date.year}';
  }
}
