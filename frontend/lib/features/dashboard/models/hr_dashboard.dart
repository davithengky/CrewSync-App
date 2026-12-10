import 'package:flutter/foundation.dart';

/// Response model for HR dashboard data.
@immutable
class HrDashboardData {
  const HrDashboardData({
    required this.totalEmployees,
    required this.activeEmployees,
    required this.todaySchedules,
    required this.draftSchedules,
    required this.pendingLeaveRequests,
    required this.attendanceSummary,
  });

  final int totalEmployees;
  final int activeEmployees;
  final int todaySchedules;
  final int draftSchedules;
  final int pendingLeaveRequests;
  final AttendanceSummaryData attendanceSummary;

  factory HrDashboardData.fromJson(Map<String, dynamic> json) {
    return HrDashboardData(
      totalEmployees: json['total_employees'] as int? ?? 0,
      activeEmployees: json['active_employees'] as int? ?? 0,
      todaySchedules: json['today_schedules'] as int? ?? 0,
      draftSchedules: json['draft_schedules'] as int? ?? 0,
      pendingLeaveRequests: json['pending_leave_requests'] as int? ?? 0,
      attendanceSummary: AttendanceSummaryData.fromJson(
        json['attendance_summary'] as Map<String, dynamic>? ?? {},
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'total_employees': totalEmployees,
    'active_employees': activeEmployees,
    'today_schedules': todaySchedules,
    'draft_schedules': draftSchedules,
    'pending_leave_requests': pendingLeaveRequests,
    'attendance_summary': attendanceSummary.toJson(),
  };
}

/// Attendance summary for HR dashboard.
@immutable
class AttendanceSummaryData {
  const AttendanceSummaryData({
    required this.present,
    required this.late,
    required this.absent,
    required this.incomplete,
  });

  final int present;
  final int late;
  final int absent;
  final int incomplete;

  int get total => present + late + absent + incomplete;

  factory AttendanceSummaryData.fromJson(Map<String, dynamic> json) {
    return AttendanceSummaryData(
      present: json['present'] as int? ?? 0,
      late: json['late'] as int? ?? 0,
      absent: json['absent'] as int? ?? 0,
      incomplete: json['incomplete'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'present': present,
    'late': late,
    'absent': absent,
    'incomplete': incomplete,
  };
}
