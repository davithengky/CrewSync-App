import '../models/dashboard_models.dart';

/// Fixture data for development when backend is not available.
/// Only used when Env.useDevFixtures is true.
class DashboardFixtureRepository {
  static OwnerDashboardData getOwnerDashboard() {
    return OwnerDashboardData(
      totalEmployees: 127,
      presentToday: 112,
      lateToday: 8,
      activeTasks: 45,
      attendanceOverview: AttendanceOverviewData(
        present: 112,
        late: 8,
        absent: 5,
        incomplete: 2,
      ),
      scheduleOverview: ScheduleOverviewData(
        todaySchedules: 24,
        totalShifts: 8,
        draftSchedules: 3,
      ),
      taskOverview: TaskOverviewData(active: 45, completed: 312, overdue: 7),
      departmentSummary: [
        DepartmentSummaryItem(id: 1, name: 'Engineering', employeeCount: 42),
        DepartmentSummaryItem(id: 2, name: 'Sales', employeeCount: 28),
        DepartmentSummaryItem(id: 3, name: 'Marketing', employeeCount: 15),
        DepartmentSummaryItem(id: 4, name: 'HR & Admin', employeeCount: 12),
        DepartmentSummaryItem(id: 5, name: 'Finance', employeeCount: 10),
        DepartmentSummaryItem(id: 6, name: 'Operations', employeeCount: 20),
      ],
      recentActivities: [
        RecentActivityItem(
          id: 1,
          type: 'employee',
          title: 'Karyawan Baru',
          description: 'Budi Santoso bergabung di Engineering',
          timestamp: DateTime.now().subtract(const Duration(hours: 2)),
        ),
        RecentActivityItem(
          id: 2,
          type: 'leave',
          title: 'Pengajuan Cuti',
          description: 'Siti Rahayu mengajukan cuti 3-5 Jan',
          timestamp: DateTime.now().subtract(const Duration(hours: 4)),
        ),
        RecentActivityItem(
          id: 3,
          type: 'schedule',
          title: 'Jadwal Dipublikasikan',
          description: 'Jadwal minggu ini untuk tim Sales',
          timestamp: DateTime.now().subtract(const Duration(hours: 6)),
        ),
        RecentActivityItem(
          id: 4,
          type: 'task',
          title: 'Tugas Baru',
          description: 'Tugas "Q4 Report" ditugaskan ke Marketing',
          timestamp: DateTime.now().subtract(const Duration(hours: 8)),
        ),
      ],
    );
  }

  static HrDashboardData getHrDashboard() {
    return HrDashboardData(
      totalEmployees: 127,
      activeEmployees: 119,
      todaySchedules: 24,
      draftSchedules: 3,
      pendingLeaveRequests: 5,
      attendanceSummary: AttendanceSummaryData(
        present: 112,
        late: 8,
        absent: 5,
        incomplete: 2,
      ),
    );
  }

  static SupervisorDashboardData getSupervisorDashboard() {
    return SupervisorDashboardData(
      teamMembers: 12,
      presentToday: 10,
      lateToday: 1,
      activeTasks: 8,
      pendingTaskReviews: 3,
      pendingLeaveApprovals: 2,
      hasApprovalPermission: true,
    );
  }

  static EmployeeDashboardData getEmployeeDashboard() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final shiftStart = today.add(const Duration(hours: 8)); // 08:00
    final shiftEnd = today.add(const Duration(hours: 17)); // 17:00

    final greeting = _getGreeting(now);

    return EmployeeDashboardData(
      greeting: greeting,
      userName: 'Andi Pratama',
      todaySchedule: EmployeeScheduleItem(
        shiftName: 'Shift Pagi',
        startTime: shiftStart,
        endTime: shiftEnd,
        workLocation: 'Kantor Pusat - Lantai 3',
        status: ScheduleStatus.upcoming,
      ),
      attendanceStatus: AttendanceStatus.notYet,
      checkInTime: null,
      checkOutTime: null,
      activeTasks: [
        TaskSummaryItem(
          id: 1,
          title: 'Persiapkan Presentasi Q4',
          dueDate: today.add(const Duration(days: 2)),
          status: TaskStatus.inProgress,
        ),
        TaskSummaryItem(
          id: 2,
          title: 'Review Kode PR #234',
          dueDate: today.add(const Duration(days: 1)),
          status: TaskStatus.pending,
        ),
        TaskSummaryItem(
          id: 3,
          title: 'Update Dokumentasi API',
          dueDate: today.add(const Duration(days: 5)),
          status: TaskStatus.pending,
        ),
      ],
      nearestDeadline: TaskSummaryItem(
        id: 2,
        title: 'Review Kode PR #234',
        dueDate: today.add(const Duration(days: 1)),
        status: TaskStatus.pending,
      ),
      leaveSummary: LeaveSummaryData(pending: 1, approved: 3, rejected: 0),
      notifications: [
        NotificationItem(
          id: 1,
          title: 'Jadwal Baru',
          message: 'Jadwal minggu depan sudah tersedia',
          timestamp: DateTime.now().subtract(const Duration(hours: 3)),
          isRead: false,
        ),
        NotificationItem(
          id: 2,
          title: 'Pengajuan Disetujui',
          message: 'Cuti tanggal 15-17 Jan disetujui',
          timestamp: DateTime.now().subtract(const Duration(days: 1)),
          isRead: true,
        ),
      ],
    );
  }

  static String _getGreeting(DateTime time) {
    final hour = time.hour;
    if (hour < 10) return 'Selamat Pagi';
    if (hour < 15) return 'Selamat Siang';
    if (hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }
}
