import 'package:flutter/foundation.dart';

/// Response model for owner dashboard data.
@immutable
class OwnerDashboardData {
  const OwnerDashboardData({
    required this.totalEmployees,
    required this.presentToday,
    required this.lateToday,
    required this.activeTasks,
    required this.attendanceOverview,
    required this.scheduleOverview,
    required this.taskOverview,
    required this.departmentSummary,
    required this.recentActivities,
  });

  final int totalEmployees;
  final int presentToday;
  final int lateToday;
  final int activeTasks;
  final AttendanceOverviewData attendanceOverview;
  final ScheduleOverviewData scheduleOverview;
  final TaskOverviewData taskOverview;
  final List<DepartmentSummaryItem> departmentSummary;
  final List<RecentActivityItem> recentActivities;

  factory OwnerDashboardData.fromJson(Map<String, dynamic> json) {
    return OwnerDashboardData(
      totalEmployees: json['total_employees'] as int? ?? 0,
      presentToday: json['present_today'] as int? ?? 0,
      lateToday: json['late_today'] as int? ?? 0,
      activeTasks: json['active_tasks'] as int? ?? 0,
      attendanceOverview: AttendanceOverviewData.fromJson(
        json['attendance_overview'] as Map<String, dynamic>? ?? {},
      ),
      scheduleOverview: ScheduleOverviewData.fromJson(
        json['schedule_overview'] as Map<String, dynamic>? ?? {},
      ),
      taskOverview: TaskOverviewData.fromJson(
        json['task_overview'] as Map<String, dynamic>? ?? {},
      ),
      departmentSummary:
          (json['department_summary'] as List<dynamic>?)
              ?.map(
                (e) =>
                    DepartmentSummaryItem.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      recentActivities:
          (json['recent_activities'] as List<dynamic>?)
              ?.map(
                (e) => RecentActivityItem.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
    'total_employees': totalEmployees,
    'present_today': presentToday,
    'late_today': lateToday,
    'active_tasks': activeTasks,
    'attendance_overview': attendanceOverview.toJson(),
    'schedule_overview': scheduleOverview.toJson(),
    'task_overview': taskOverview.toJson(),
    'department_summary': departmentSummary.map((e) => e.toJson()).toList(),
    'recent_activities': recentActivities.map((e) => e.toJson()).toList(),
  };
}

/// Attendance breakdown for dashboard overview.
@immutable
class AttendanceOverviewData {
  const AttendanceOverviewData({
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

  factory AttendanceOverviewData.fromJson(Map<String, dynamic> json) {
    return AttendanceOverviewData(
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

/// Schedule breakdown for dashboard overview.
@immutable
class ScheduleOverviewData {
  const ScheduleOverviewData({
    required this.todaySchedules,
    required this.totalShifts,
    required this.draftSchedules,
  });

  final int todaySchedules;
  final int totalShifts;
  final int draftSchedules;

  factory ScheduleOverviewData.fromJson(Map<String, dynamic> json) {
    return ScheduleOverviewData(
      todaySchedules: json['today_schedules'] as int? ?? 0,
      totalShifts: json['total_shifts'] as int? ?? 0,
      draftSchedules: json['draft_schedules'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'today_schedules': todaySchedules,
    'total_shifts': totalShifts,
    'draft_schedules': draftSchedules,
  };
}

/// Task breakdown for dashboard overview.
@immutable
class TaskOverviewData {
  const TaskOverviewData({
    required this.active,
    required this.completed,
    required this.overdue,
  });

  final int active;
  final int completed;
  final int overdue;

  factory TaskOverviewData.fromJson(Map<String, dynamic> json) {
    return TaskOverviewData(
      active: json['active'] as int? ?? 0,
      completed: json['completed'] as int? ?? 0,
      overdue: json['overdue'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'active': active,
    'completed': completed,
    'overdue': overdue,
  };
}

/// Department summary item for owner dashboard.
@immutable
class DepartmentSummaryItem {
  const DepartmentSummaryItem({
    required this.id,
    required this.name,
    required this.employeeCount,
  });

  final int id;
  final String name;
  final int employeeCount;

  factory DepartmentSummaryItem.fromJson(Map<String, dynamic> json) {
    return DepartmentSummaryItem(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      employeeCount: json['employee_count'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'employee_count': employeeCount,
  };
}

/// Recent activity item for dashboard.
@immutable
class RecentActivityItem {
  const RecentActivityItem({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.timestamp,
  });

  final int id;
  final String type;
  final String title;
  final String description;
  final DateTime timestamp;

  factory RecentActivityItem.fromJson(Map<String, dynamic> json) {
    return RecentActivityItem(
      id: json['id'] as int? ?? 0,
      type: json['type'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'title': title,
    'description': description,
    'timestamp': timestamp.toIso8601String(),
  };
}
