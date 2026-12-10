import 'package:flutter/foundation.dart';

/// Response model for supervisor dashboard data.
@immutable
class SupervisorDashboardData {
  const SupervisorDashboardData({
    required this.teamMembers,
    required this.presentToday,
    required this.lateToday,
    required this.activeTasks,
    required this.pendingTaskReviews,
    required this.pendingLeaveApprovals,
    this.hasApprovalPermission = false,
  });

  final int teamMembers;
  final int presentToday;
  final int lateToday;
  final int activeTasks;
  final int pendingTaskReviews;
  final int pendingLeaveApprovals;
  final bool hasApprovalPermission;

  factory SupervisorDashboardData.fromJson(Map<String, dynamic> json) {
    return SupervisorDashboardData(
      teamMembers: json['team_members'] as int? ?? 0,
      presentToday: json['present_today'] as int? ?? 0,
      lateToday: json['late_today'] as int? ?? 0,
      activeTasks: json['active_tasks'] as int? ?? 0,
      pendingTaskReviews: json['pending_task_reviews'] as int? ?? 0,
      pendingLeaveApprovals: json['pending_leave_approvals'] as int? ?? 0,
      hasApprovalPermission: json['has_approval_permission'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'team_members': teamMembers,
    'present_today': presentToday,
    'late_today': lateToday,
    'active_tasks': activeTasks,
    'pending_task_reviews': pendingTaskReviews,
    'pending_leave_approvals': pendingLeaveApprovals,
    'has_approval_permission': hasApprovalPermission,
  };
}
