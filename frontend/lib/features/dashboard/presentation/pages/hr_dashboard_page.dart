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

class HrDashboardPage extends ConsumerWidget {
  const HrDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(hrDashboardProvider);

    return AppLayoutShell(
      title: 'Dashboard HR',
      showBottomNav: true,
      child: dashboardAsync.when(
        loading: () => const Center(child: AppLoading()),
        error: (error, stack) => AppErrorState(
          message: 'Gagal memuat dashboard',
          onRetry: () => ref.refresh(hrDashboardProvider),
        ),
        data: (data) => _buildDashboard(context, data),
      ),
    );
  }

  Widget _buildDashboard(BuildContext context, HrDashboardData data) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              'Dashboard HR & Admin',
              style: AppTextStyles.headingTwo.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // Summary cards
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
                        label: 'Aktif',
                        value: data.activeEmployees.toString(),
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
                        label: 'Jadwal Hari Ini',
                        value: data.todaySchedules.toString(),
                        icon: Icons.calendar_month_outlined,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: DashboardSummaryCard(
                        label: 'Draft Jadwal',
                        value: data.draftSchedules.toString(),
                        icon: Icons.edit_calendar_outlined,
                        iconColor: AppColors.warning,
                        backgroundColor: const Color(0xFFFEF3C7),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                DashboardSummaryCard(
                  label: 'Pengajuan Cuti Pending',
                  value: data.pendingLeaveRequests.toString(),
                  icon: Icons.pending_actions_outlined,
                  iconColor: const Color(0xFF0284C7),
                  backgroundColor: const Color(0xFFE0F2FE),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xl),

          // Attendance Summary
          DashboardSectionHeader(title: 'Ringkasan Absensi Hari Ini'),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: _buildAttendanceSummary(data.attendanceSummary),
          ),

          const SizedBox(height: AppSpacing.xl),

          // Quick Actions
          DashboardSectionHeader(title: 'Aksi Cepat'),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: _buildQuickActions(context),
          ),

          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildAttendanceSummary(AttendanceSummaryData data) {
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

  Widget _buildQuickActions(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.lg,
      children: [
        QuickActionButton(
          label: 'Tambah Karyawan',
          icon: Icons.person_add_outlined,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur akan tersedia di Sprint berikutnya'),
              ),
            );
          },
        ),
        QuickActionButton(
          label: 'Buat Jadwal',
          icon: Icons.add_circle_outline,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur akan tersedia di Sprint berikutnya'),
              ),
            );
          },
        ),
        QuickActionButton(
          label: 'Kelola Shift',
          icon: Icons.schedule_outlined,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur akan tersedia di Sprint berikutnya'),
              ),
            );
          },
        ),
        QuickActionButton(
          label: 'Lihat Absensi',
          icon: Icons.fact_check_outlined,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur akan tersedia di Sprint berikutnya'),
              ),
            );
          },
        ),
        QuickActionButton(
          label: 'Review Cuti',
          icon: Icons.event_busy_outlined,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur akan tersedia di Sprint berikutnya'),
              ),
            );
          },
        ),
      ],
    );
  }
}
