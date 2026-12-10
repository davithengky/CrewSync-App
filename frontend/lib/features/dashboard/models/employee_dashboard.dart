import 'package:flutter/foundation.dart';

/// Response model for employee dashboard data.
@immutable
class EmployeeDashboardData {
  const EmployeeDashboardData({
    required this.greeting,
    required this.userName,
    required this.todaySchedule,
    required this.attendanceStatus,
    required this.checkInTime,
    required this.checkOutTime,
    required this.activeTasks,
    required this.nearestDeadline,
    required this.leaveSummary,
    required this.notifications,
  });

  final String greeting;
  final String userName;
  final EmployeeScheduleItem todaySchedule;
  final AttendanceStatus attendanceStatus;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final List<TaskSummaryItem> activeTasks;
  final TaskSummaryItem? nearestDeadline;
  final LeaveSummaryData leaveSummary;
  final List<NotificationItem> notifications;

  factory EmployeeDashboardData.fromJson(Map<String, dynamic> json) {
    return EmployeeDashboardData(
      greeting: json['greeting'] as String? ?? 'Halo',
      userName: json['user_name'] as String? ?? '',
      todaySchedule: EmployeeScheduleItem.fromJson(
        json['today_schedule'] as Map<String, dynamic>? ?? {},
      ),
      attendanceStatus: _parseAttendanceStatus(
        json['attendance_status'] as String?,
      ),
      checkInTime: json['check_in_time'] != null
          ? DateTime.tryParse(json['check_in_time'] as String)
          : null,
      checkOutTime: json['check_out_time'] != null
          ? DateTime.tryParse(json['check_out_time'] as String)
          : null,
      activeTasks:
          (json['active_tasks'] as List<dynamic>?)
              ?.map((e) => TaskSummaryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      nearestDeadline: json['nearest_deadline'] != null
          ? TaskSummaryItem.fromJson(
              json['nearest_deadline'] as Map<String, dynamic>,
            )
          : null,
      leaveSummary: LeaveSummaryData.fromJson(
        json['leave_summary'] as Map<String, dynamic>? ?? {},
      ),
      notifications:
          (json['notifications'] as List<dynamic>?)
              ?.map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  static AttendanceStatus _parseAttendanceStatus(String? status) {
    switch (status) {
      case 'checked_in':
        return AttendanceStatus.checkedIn;
      case 'checked_out':
        return AttendanceStatus.checkedOut;
      case 'not_yet':
        return AttendanceStatus.notYet;
      default:
        return AttendanceStatus.notYet;
    }
  }

  Map<String, dynamic> toJson() => {
    'greeting': greeting,
    'user_name': userName,
    'today_schedule': todaySchedule.toJson(),
    'attendance_status': _attendanceStatusToString(attendanceStatus),
    'check_in_time': checkInTime?.toIso8601String(),
    'check_out_time': checkOutTime?.toIso8601String(),
    'active_tasks': activeTasks.map((e) => e.toJson()).toList(),
    'nearest_deadline': nearestDeadline?.toJson(),
    'leave_summary': leaveSummary.toJson(),
    'notifications': notifications.map((e) => e.toJson()).toList(),
  };

  String _attendanceStatusToString(AttendanceStatus status) {
    switch (status) {
      case AttendanceStatus.checkedIn:
        return 'checked_in';
      case AttendanceStatus.checkedOut:
        return 'checked_out';
      case AttendanceStatus.notYet:
        return 'not_yet';
    }
  }
}

enum AttendanceStatus { notYet, checkedIn, checkedOut }

/// Schedule item for employee dashboard.
@immutable
class EmployeeScheduleItem {
  const EmployeeScheduleItem({
    required this.shiftName,
    required this.startTime,
    required this.endTime,
    required this.workLocation,
    this.status = ScheduleStatus.upcoming,
  });

  final String shiftName;
  final DateTime startTime;
  final DateTime endTime;
  final String workLocation;
  final ScheduleStatus status;

  factory EmployeeScheduleItem.fromJson(Map<String, dynamic> json) {
    return EmployeeScheduleItem(
      shiftName: json['shift_name'] as String? ?? '',
      startTime: json['start_time'] != null
          ? DateTime.tryParse(json['start_time'] as String) ?? DateTime.now()
          : DateTime.now(),
      endTime: json['end_time'] != null
          ? DateTime.tryParse(json['end_time'] as String) ?? DateTime.now()
          : DateTime.now(),
      workLocation: json['work_location'] as String? ?? '',
      status: _parseScheduleStatus(json['status'] as String?),
    );
  }

  static ScheduleStatus _parseScheduleStatus(String? status) {
    switch (status) {
      case 'upcoming':
        return ScheduleStatus.upcoming;
      case 'in_progress':
        return ScheduleStatus.inProgress;
      case 'completed':
        return ScheduleStatus.completed;
      default:
        return ScheduleStatus.upcoming;
    }
  }

  Map<String, dynamic> toJson() => {
    'shift_name': shiftName,
    'start_time': startTime.toIso8601String(),
    'end_time': endTime.toIso8601String(),
    'work_location': workLocation,
    'status': _statusToString(status),
  };

  String _statusToString(ScheduleStatus status) {
    switch (status) {
      case ScheduleStatus.upcoming:
        return 'upcoming';
      case ScheduleStatus.inProgress:
        return 'in_progress';
      case ScheduleStatus.completed:
        return 'completed';
    }
  }
}

enum ScheduleStatus { upcoming, inProgress, completed }

/// Task summary for employee dashboard.
@immutable
class TaskSummaryItem {
  const TaskSummaryItem({
    required this.id,
    required this.title,
    required this.dueDate,
    required this.status,
  });

  final int id;
  final String title;
  final DateTime dueDate;
  final TaskStatus status;

  factory TaskSummaryItem.fromJson(Map<String, dynamic> json) {
    return TaskSummaryItem(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      dueDate: json['due_date'] != null
          ? DateTime.tryParse(json['due_date'] as String) ?? DateTime.now()
          : DateTime.now(),
      status: _parseTaskStatus(json['status'] as String?),
    );
  }

  static TaskStatus _parseTaskStatus(String? status) {
    switch (status) {
      case 'pending':
        return TaskStatus.pending;
      case 'in_progress':
        return TaskStatus.inProgress;
      case 'completed':
        return TaskStatus.completed;
      case 'overdue':
        return TaskStatus.overdue;
      default:
        return TaskStatus.pending;
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'due_date': dueDate.toIso8601String(),
    'status': _statusToString(status),
  };

  String _statusToString(TaskStatus status) {
    switch (status) {
      case TaskStatus.pending:
        return 'pending';
      case TaskStatus.inProgress:
        return 'in_progress';
      case TaskStatus.completed:
        return 'completed';
      case TaskStatus.overdue:
        return 'overdue';
    }
  }
}

enum TaskStatus { pending, inProgress, completed, overdue }

/// Leave summary for employee dashboard.
@immutable
class LeaveSummaryData {
  const LeaveSummaryData({
    required this.pending,
    required this.approved,
    required this.rejected,
  });

  final int pending;
  final int approved;
  final int rejected;

  int get total => pending + approved + rejected;

  factory LeaveSummaryData.fromJson(Map<String, dynamic> json) {
    return LeaveSummaryData(
      pending: json['pending'] as int? ?? 0,
      approved: json['approved'] as int? ?? 0,
      rejected: json['rejected'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'pending': pending,
    'approved': approved,
    'rejected': rejected,
  };
}

/// Notification item for employee dashboard.
@immutable
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    this.isRead = false,
  });

  final int id;
  final String title;
  final String message;
  final DateTime timestamp;
  final bool isRead;

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
      isRead: json['is_read'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'message': message,
    'timestamp': timestamp.toIso8601String(),
    'is_read': isRead,
  };
}
