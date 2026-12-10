import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/widgets/app_error_state.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../../../shared/widgets/app_layout_shell.dart';
import '../../models/dashboard_models.dart';
import '../providers/owner_dashboard_provider.dart';
import '../widgets/dashboard_widgets.dart';

class SupervisorDashboardPage extends ConsumerWidget {
  const SupervisorDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(supervisorDashboardProvider);

    return AppLayoutShell(
      title: 'Dashboard Supervisor',
      showBottomNav: true,
      child: dashboardAsync.when(
        loading: () => const Center(child: AppLoading()),
        error: (error, stack) => AppErrorState(
          message: 'Gagal memuat dashboard',
          onRetry: () => ref.refresh(supervisorDashboardProvider),
        ),
        data: (data) => _buildDashboard(context, data),
      ),
    );
  }

  Widget _buildDashboard(BuildContext context, SupervisorDashboardData data) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              'Dashboard Supervisor',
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
                        label: 'Anggota Tim',
                        value: data.teamMembers.toString(),
                        icon: Icons.groups_outlined,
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
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: DashboardSummaryCard(
                        label: 'Tugas Pending Review',
                        value: data.pendingTaskReviews.toString(),
                        icon: Icons.rate_review_outlined,
                        iconColor: const Color(0xFF0284C7),
                        backgroundColor: const Color(0xFFE0F2FE),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: data.hasApprovalPermission
                          ? DashboardSummaryCard(
                              label: 'Cuti Pending',
                              value: data.pendingLeaveApprovals.toString(),
                              icon: Icons.pending_actions_outlined,
                              iconColor: AppColors.warning,
                              backgroundColor: const Color(0xFFFEF3C7),
                            )
                          : const SizedBox(),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xl),

          // Quick Actions
          DashboardSectionHeader(title: 'Aksi Cepat'),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: _buildQuickActions(context, data),
          ),

          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildQuickActions(
    BuildContext context,
    SupervisorDashboardData data,
  ) {
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.lg,
      children: [
        QuickActionButton(
          label: 'Buat Tugas',
          icon: Icons.add_task_outlined,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur akan tersedia di Sprint berikutnya'),
              ),
            );
          },
        ),
        QuickActionButton(
          label: 'Lihat Tim',
          icon: Icons.groups_outlined,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur akan tersedia di Sprint berikutnya'),
              ),
            );
          },
        ),
        QuickActionButton(
          label: 'Lihat Jadwal',
          icon: Icons.calendar_month_outlined,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur akan tersedia di Sprint berikutnya'),
              ),
            );
          },
        ),
        QuickActionButton(
          label: 'Review Tugas',
          icon: Icons.rate_review_outlined,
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
      ],
    );
  }
}
