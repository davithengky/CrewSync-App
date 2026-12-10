import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_error_state.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../../../shared/widgets/app_layout_shell.dart';
import '../../models/dashboard_models.dart';
import '../providers/owner_dashboard_provider.dart';
import '../widgets/dashboard_widgets.dart';

class EmployeeDashboardPage extends ConsumerWidget {
  const EmployeeDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(employeeDashboardProvider);

    return AppLayoutShell(
      title: 'Dashboard Karyawan',
      showBottomNav: true,
      child: dashboardAsync.when(
        loading: () => const Center(child: AppLoading()),
        error: (error, stack) => AppErrorState(
          message: 'Gagal memuat dashboard',
          onRetry: () => ref.refresh(employeeDashboardProvider),
        ),
        data: (data) => _buildDashboard(context, ref, data),
      ),
    );
  }

  Widget _buildDashboard(
    BuildContext context,
    WidgetRef ref,
    EmployeeDashboardData data,
  ) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header dengan greeting
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(AppRadius.large),
                bottomRight: Radius.circular(AppRadius.large),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${data.greeting},',
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.primaryLight,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    data.userName,
                    style: AppTextStyles.headingOne.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Today's Schedule Card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: _buildScheduleCard(data.todaySchedule),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Attendance Card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: _buildAttendanceCard(context, data),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Active Tasks
          if (data.activeTasks.isNotEmpty) ...[
            DashboardSectionHeader(
              title: 'Tugas Aktif',
              actionLabel: 'Lihat Semua',
              onAction: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Fitur akan tersedia di Sprint berikutnya'),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                children: data.activeTasks
                    .take(3)
                    .map((task) => _buildTaskItem(task))
                    .toList(),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],

          // Leave Summary
          DashboardSectionHeader(title: 'Ringkasan Cuti'),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: _buildLeaveSummary(data.leaveSummary),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Recent Notifications
          if (data.notifications.isNotEmpty) ...[
            DashboardSectionHeader(
              title: 'Notifikasi Terbaru',
              actionLabel: 'Lihat Semua',
              onAction: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Fitur akan tersedia di Sprint berikutnya'),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Column(
              children: data.notifications
                  .take(3)
                  .map((notification) => _buildNotificationItem(notification))
                  .toList(),
            ),
          ],

          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildScheduleCard(EmployeeScheduleItem schedule) {
    final timeFormat = DateFormat.Hm();

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Jadwal Hari Ini',
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
              _buildScheduleStatusBadge(schedule.status),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            schedule.shiftName,
            style: AppTextStyles.headingThree.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(Icons.access_time, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${timeFormat.format(schedule.startTime)} - ${timeFormat.format(schedule.endTime)}',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  schedule.workLocation,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleStatusBadge(ScheduleStatus status) {
    final (label, color) = switch (status) {
      ScheduleStatus.upcoming => ('Akan Datang', AppColors.info),
      ScheduleStatus.inProgress => ('Berlangsung', AppColors.success),
      ScheduleStatus.completed => ('Selesai', AppColors.textSecondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildAttendanceCard(
    BuildContext context,
    EmployeeDashboardData data,
  ) {
    final timeFormat = DateFormat.Hm();

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status Absensi',
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _buildAttendanceStatus(
                  'Check-In',
                  data.checkInTime != null
                      ? timeFormat.format(data.checkInTime!)
                      : '--:--',
                  data.attendanceStatus != AttendanceStatus.notYet,
                  Icons.login,
                ),
              ),
              Container(width: 1, height: 40, color: AppColors.border),
              Expanded(
                child: _buildAttendanceStatus(
                  'Check-Out',
                  data.checkOutTime != null
                      ? timeFormat.format(data.checkOutTime!)
                      : '--:--',
                  data.attendanceStatus == AttendanceStatus.checkedOut,
                  Icons.logout,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Check-In',
                  onPressed: data.attendanceStatus == AttendanceStatus.notYet
                      ? () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Fitur akan tersedia di Sprint berikutnya',
                              ),
                            ),
                          );
                        }
                      : null,
                  fullWidth: true,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppButton(
                  label: 'Check-Out',
                  onPressed: data.attendanceStatus == AttendanceStatus.checkedIn
                      ? () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Fitur akan tersedia di Sprint berikutnya',
                              ),
                            ),
                          );
                        }
                      : null,
                  variant: AppButtonVariant.secondary,
                  fullWidth: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceStatus(
    String label,
    String time,
    bool isDone,
    IconData icon,
  ) {
    return Column(
      children: [
        Icon(
          icon,
          color: isDone ? AppColors.success : AppColors.textMuted,
          size: 24,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          time,
          style: AppTextStyles.headingThree.copyWith(
            fontWeight: FontWeight.bold,
            color: isDone ? AppColors.textPrimary : AppColors.textMuted,
          ),
        ),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildTaskItem(TaskSummaryItem task) {
    final dateFormat = DateFormat('d MMM');

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: _getTaskStatusColor(task.status),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Deadline: ${dateFormat.format(task.dueDate)}',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getTaskStatusColor(TaskStatus status) {
    return switch (status) {
      TaskStatus.pending => AppColors.textMuted,
      TaskStatus.inProgress => AppColors.info,
      TaskStatus.completed => AppColors.success,
      TaskStatus.overdue => AppColors.error,
    };
  }

  Widget _buildLeaveSummary(LeaveSummaryData data) {
    return Row(
      children: [
        Expanded(
          child: _buildLeaveStat('Pending', data.pending, AppColors.warning),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _buildLeaveStat('Disetujui', data.approved, AppColors.success),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _buildLeaveStat('Ditolak', data.rejected, AppColors.error),
        ),
      ],
    );
  }

  Widget _buildLeaveStat(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        children: [
          Text(
            count.toString(),
            style: AppTextStyles.headingTwo.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(label, style: AppTextStyles.caption.copyWith(color: color)),
        ],
      ),
    );
  }

  Widget _buildNotificationItem(NotificationItem notification) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: notification.isRead ? AppColors.surface : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: notification.isRead
              ? AppColors.border
              : AppColors.primary.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!notification.isRead)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(top: 6),
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
            ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.title,
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  notification.message,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
