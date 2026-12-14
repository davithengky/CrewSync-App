import 'package:flutter/material.dart';

import '../../core/utils/json.dart';

class Paged<T> {
  final List<T> items;
  final int page, lastPage, total;
  final Map<String, dynamic> meta;
  const Paged(this.items, this.page, this.lastPage, this.total, [this.meta = const {}]);

  static Paged<T> from<T>(dynamic data, Map<String, dynamic> meta, T Function(Map<String, dynamic>) f) {
    final items = asList(data).map((e) => f(asMap(e))).toList();
    return Paged<T>(
      items,
      asInt(meta['page'] ?? meta['current_page'], 1),
      asInt(meta['last_page'], 1),
      asInt(meta['total'], items.length),
      meta,
    );
  }
}

class IdName {
  final int id;
  final String name;
  final String? code;
  const IdName(this.id, this.name, {this.code});
  static IdName? from(dynamic v) =>
      v is Map ? IdName(asInt(v['id']), asStr(v['name']), code: v['employee_code']?.toString()) : null;
}

class UserProfile {
  final int id;
  final int? employeeId;
  final String name, email, role;
  final String? phone, code;
  final List<String> permissions;
  final IdName? department, position, location;
  const UserProfile({
    required this.id, this.employeeId, required this.name, required this.email, required this.role,
    this.phone, this.code, this.permissions = const [], this.department, this.position, this.location,
  });

  bool get isApprover => role == 'owner' || role == 'hr' || permissions.contains('leave.approve');
  bool get isAdmin => role == 'owner' || role == 'hr';
  String get roleLabel =>
      const {'owner': 'Owner', 'hr': 'HR / Admin', 'supervisor': 'Supervisor', 'employee': 'Employee'}[role] ?? role;

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        id: asInt(j['id']),
        employeeId: j['employee_id'] == null ? asInt(j['id']) : asInt(j['employee_id']),
        name: asStr(j['name']),
        email: asStr(j['email']),
        role: asStr(j['role'], 'employee'),
        phone: j['phone']?.toString(),
        code: j['employee_code']?.toString(),
        permissions: asList(j['permissions']).map((e) => e.toString()).toList(),
        department: IdName.from(j['department']),
        position: IdName.from(j['position']),
        location: IdName.from(j['work_location']),
      );
}

class Employee {
  final int id;
  final String code, name, email, role;
  final String? phone;
  final bool isActive;
  final DateTime? joinDate;
  final IdName? department, position, location, supervisor;
  const Employee({
    required this.id, required this.code, required this.name, required this.email, required this.role,
    this.phone, this.isActive = true, this.joinDate, this.department, this.position, this.location, this.supervisor,
  });

  factory Employee.fromJson(Map<String, dynamic> j) => Employee(
        id: asInt(j['id']),
        code: asStr(j['employee_code']),
        name: asStr(j['name']),
        email: asStr(j['email']),
        role: asStr(j['role'], 'employee'),
        phone: j['phone']?.toString(),
        isActive: asBool(j['is_active'], true),
        joinDate: asDate(j['join_date']),
        department: IdName.from(j['department']),
        position: IdName.from(j['position']),
        location: IdName.from(j['work_location']),
        supervisor: IdName.from(j['supervisor']),
      );
}

class WorkLocation {
  final int id;
  final String name, address;
  final double lat, lng;
  final int radius;
  const WorkLocation(this.id, this.name, this.address, this.lat, this.lng, this.radius);
  static WorkLocation? from(dynamic v) {
    if (v is! Map) return null;
    return WorkLocation(asInt(v['id']), asStr(v['name']), asStr(v['address']),
        asDouble(v['latitude']), asDouble(v['longitude']), asInt(v['attendance_radius_m'], 100));
  }
}

class Attendance {
  final int? id, scheduleId;
  final IdName? employee, department;
  final DateTime? checkInAt, checkOutAt;
  final String status;
  final double? distance, checkInAccuracy, checkOutAccuracy;
  final String? notes;
  final Schedule? schedule;
  const Attendance({
    this.id, this.scheduleId, this.employee, this.department, this.checkInAt, this.checkOutAt,
    required this.status, this.distance, this.checkInAccuracy, this.checkOutAccuracy, this.notes, this.schedule,
  });

  factory Attendance.fromJson(Map<String, dynamic> j) => Attendance(
        id: j['id'] == null ? null : asInt(j['id']),
        scheduleId: j['schedule_id'] == null ? null : asInt(j['schedule_id']),
        employee: IdName.from(j['employee']),
        department: IdName.from(j['department']),
        checkInAt: asDate(j['check_in_at']),
        checkOutAt: asDate(j['check_out_at']),
        status: asStr(j['status'], 'present'),
        distance: j['check_in_distance_m'] == null ? null : asDouble(j['check_in_distance_m']),
        checkInAccuracy: j['check_in_accuracy_m'] == null ? null : asDouble(j['check_in_accuracy_m']),
        checkOutAccuracy: j['check_out_accuracy_m'] == null ? null : asDouble(j['check_out_accuracy_m']),
        notes: j['notes']?.toString(),
        schedule: j['schedule'] is Map ? Schedule.fromJson(asMap(j['schedule'])) : null,
      );
}

class AttendanceCorrection {
  final int id, attendanceId;
  final IdName employee;
  final String reason, status;
  final DateTime? requestedCheckInAt, requestedCheckOutAt, createdAt, reviewedAt;
  final String? reviewer, reviewNote;
  final Attendance? attendance;
  const AttendanceCorrection({
    required this.id, required this.attendanceId, required this.employee, required this.reason,
    required this.status, this.requestedCheckInAt, this.requestedCheckOutAt, this.createdAt,
    this.reviewedAt, this.reviewer, this.reviewNote, this.attendance,
  });

  bool get pending => status == 'pending';
  factory AttendanceCorrection.fromJson(Map<String, dynamic> j) => AttendanceCorrection(
        id: asInt(j['id']),
        attendanceId: asInt(j['attendance_id']),
        employee: IdName.from(j['employee']) ?? const IdName(0, ''),
        reason: asStr(j['reason']),
        status: asStr(j['status'], 'pending'),
        requestedCheckInAt: asDate(j['requested_check_in_at']),
        requestedCheckOutAt: asDate(j['requested_check_out_at']),
        createdAt: asDate(j['created_at']),
        reviewedAt: asDate(j['reviewed_at']),
        reviewer: j['reviewer']?.toString(),
        reviewNote: j['review_note']?.toString(),
        attendance: j['attendance'] is Map ? Attendance.fromJson(asMap(j['attendance'])) : null,
      );
}

class Schedule {
  final int id;
  final IdName employee;
  final IdName? shift;
  final WorkLocation? location;
  final DateTime workDate, startAt, endAt;
  final String status;
  final DateTime? publishedAt;
  final IdName? createdBy;
  final String? notes;
  final Attendance? attendance;
  final List<Map<String, dynamic>> history;
  const Schedule({
    required this.id, required this.employee, this.shift, this.location, required this.workDate,
    required this.startAt, required this.endAt, required this.status, this.publishedAt,
    this.createdBy, this.notes, this.attendance, this.history = const [],
  });

  bool get overnight => !DateUtils.isSameDay(startAt, endAt);
  String get timeRange => '${_hm(startAt)} – ${_hm(endAt)}${overnight ? ' (+1)' : ''}';
  static String _hm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  factory Schedule.fromJson(Map<String, dynamic> j) => Schedule(
        id: asInt(j['id']),
        employee: IdName.from(j['employee']) ?? const IdName(0, ''),
        shift: IdName.from(j['shift']),
        location: WorkLocation.from(j['work_location']),
        workDate: asDate(j['work_date']) ?? DateTime.now(),
        startAt: asDate(j['start_at']) ?? DateTime.now(),
        endAt: asDate(j['end_at']) ?? DateTime.now(),
        status: asStr(j['status'], 'draft'),
        publishedAt: asDate(j['published_at']),
        createdBy: IdName.from(j['created_by']),
        notes: j['notes']?.toString(),
        attendance: j['attendance'] is Map ? Attendance.fromJson(asMap(j['attendance'])) : null,
        history: asList(j['history']).map((e) => asMap(e)).toList(),
      );
}

class Attachment {
  final int id, size;
  final String name, mime;
  const Attachment(this.id, this.name, this.mime, this.size);
  factory Attachment.fromJson(Map<String, dynamic> j) =>
      Attachment(asInt(j['id']), asStr(j['original_name']), asStr(j['mime_type']), asInt(j['file_size']));
}

class Assignment {
  final int id, taskId, commentsCount;
  final IdName employee;
  final String status;
  final DateTime? startedAt, submittedAt, reviewedAt;
  final String? reviewer, reviewNote, submissionNote;
  final List<Attachment> attachments;
  const Assignment({
    required this.id, required this.taskId, required this.employee, required this.status,
    this.startedAt, this.submittedAt, this.reviewedAt, this.reviewer, this.reviewNote,
    this.submissionNote, this.attachments = const [], this.commentsCount = 0,
  });
  factory Assignment.fromJson(Map<String, dynamic> j) => Assignment(
        id: asInt(j['id']),
        taskId: asInt(j['task_id']),
        employee: IdName.from(j['employee']) ?? const IdName(0, ''),
        status: asStr(j['status'], 'todo'),
        startedAt: asDate(j['started_at']),
        submittedAt: asDate(j['submitted_at']),
        reviewedAt: asDate(j['reviewed_at']),
        reviewer: j['reviewer']?.toString(),
        reviewNote: j['review_note']?.toString(),
        submissionNote: j['submission_note']?.toString(),
        attachments: asList(j['attachments']).map((e) => Attachment.fromJson(asMap(e))).toList(),
        commentsCount: asInt(j['comments_count']),
      );
}

class Task {
  final int id;
  final String title, priority, status;
  final String? description;
  final DateTime? dueAt, createdAt;
  final IdName? location, createdBy;
  final List<Assignment> assignments;
  const Task({
    required this.id, required this.title, required this.priority, required this.status,
    this.description, this.dueAt, this.createdAt, this.location, this.createdBy, this.assignments = const [],
  });
  bool get overdue => dueAt != null && dueAt!.isBefore(DateTime.now()) && status != 'approved';
  factory Task.fromJson(Map<String, dynamic> j) => Task(
        id: asInt(j['id']),
        title: asStr(j['title']),
        priority: asStr(j['priority'], 'medium'),
        status: asStr(j['status'], 'todo'),
        description: j['description']?.toString(),
        dueAt: asDate(j['due_at']),
        createdAt: asDate(j['created_at']),
        location: IdName.from(j['work_location']),
        createdBy: IdName.from(j['created_by']),
        assignments: asList(j['assignments']).map((e) => Assignment.fromJson(asMap(e))).toList(),
      );
}

class TaskComment {
  final int id;
  final String author, body;
  final DateTime? createdAt;
  const TaskComment(this.id, this.author, this.body, this.createdAt);
  factory TaskComment.fromJson(Map<String, dynamic> j) =>
      TaskComment(asInt(j['id']), asStr(asMap(j['user'])['name']), asStr(j['body']), asDate(j['created_at']));
}

class LeaveType {
  final int id;
  final String name;
  final bool requiresAttachment;
  const LeaveType(this.id, this.name, this.requiresAttachment);
  factory LeaveType.fromJson(Map<String, dynamic> j) =>
      LeaveType(asInt(j['id']), asStr(j['name']), asBool(j['requires_attachment']));
}

class LeaveRequest {
  final int id;
  final IdName employee;
  final IdName? type;
  final DateTime startDate, endDate;
  final DateTime? createdAt, reviewedAt;
  final String reason, status;
  final String? attachmentName, reviewer, reviewNote;
  const LeaveRequest({
    required this.id, required this.employee, this.type, required this.startDate, required this.endDate,
    required this.reason, required this.status, this.createdAt, this.reviewedAt, this.attachmentName,
    this.reviewer, this.reviewNote,
  });
  int get days => endDate.difference(startDate).inDays + 1;
  factory LeaveRequest.fromJson(Map<String, dynamic> j) => LeaveRequest(
        id: asInt(j['id']),
        employee: IdName.from(j['employee']) ?? const IdName(0, ''),
        type: IdName.from(j['leave_type']),
        startDate: asDate(j['start_date']) ?? DateTime.now(),
        endDate: asDate(j['end_date']) ?? DateTime.now(),
        reason: asStr(j['reason']),
        status: asStr(j['status'], 'pending'),
        createdAt: asDate(j['created_at']),
        reviewedAt: asDate(j['reviewed_at']),
        attachmentName: j['attachment_name']?.toString(),
        reviewer: j['reviewer']?.toString(),
        reviewNote: j['review_note']?.toString(),
      );
}

class AppNotification {
  final int id;
  final String type, title, body;
  final String? route;
  final DateTime? readAt, createdAt;
  const AppNotification(this.id, this.type, this.title, this.body, this.route, this.readAt, this.createdAt);
  bool get unread => readAt == null;
  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        asInt(j['id']), asStr(j['type']), asStr(j['title']), asStr(j['body']),
        asMap(j['data'])['route']?.toString(), asDate(j['read_at']), asDate(j['created_at']));
}

class Criteria {
  final int id;
  final String name;
  final double weight;
  const Criteria(this.id, this.name, this.weight);
  factory Criteria.fromJson(Map<String, dynamic> j) =>
      Criteria(asInt(j['id']), asStr(j['name']), asDouble(j['weight']));
}

class Review {
  final int id;
  final IdName employee;
  final String reviewer;
  final DateTime periodStart, periodEnd;
  final double total;
  final String? comments;
  final List<Map<String, dynamic>> items;
  const Review(this.id, this.employee, this.reviewer, this.periodStart, this.periodEnd, this.total, this.comments, this.items);
  factory Review.fromJson(Map<String, dynamic> j) => Review(
        asInt(j['id']),
        IdName.from(j['employee']) ?? const IdName(0, ''),
        asStr(asMap(j['reviewer'])['name']),
        asDate(j['period_start']) ?? DateTime.now(),
        asDate(j['period_end']) ?? DateTime.now(),
        asDouble(j['total_score']),
        j['comments']?.toString(),
        asList(j['items']).map((e) => asMap(e)).toList(),
      );
}

class ReportData {
  final List<Map<String, dynamic>> summary, chartItems;
  final String chartType;
  final List<String> columns;
  final List<List<String>> rows;
  final int page, lastPage, total;
  const ReportData(this.summary, this.chartType, this.chartItems, this.columns, this.rows, this.page, this.lastPage, this.total);
  factory ReportData.from(Map<String, dynamic> d, Map<String, dynamic> meta) {
    final chart = asMap(d['chart']);
    return ReportData(
      asList(d['summary']).map((e) => asMap(e)).toList(),
      asStr(chart['type'], 'bar'),
      asList(chart['items']).map((e) => asMap(e)).toList(),
      asList(d['columns']).map((e) => e.toString()).toList(),
      asList(d['rows']).map((r) => asList(r).map((c) => c.toString()).toList()).toList(),
      asInt(meta['page'], 1), asInt(meta['last_page'], 1), asInt(meta['total']),
    );
  }
}

class AuditLog {
  final int id;
  final String actor, action, subject;
  final DateTime? createdAt;
  const AuditLog(this.id, this.actor, this.action, this.subject, this.createdAt);
  factory AuditLog.fromJson(Map<String, dynamic> j) => AuditLog(
        asInt(j['id']), asStr(asMap(j['actor'])['name'], 'System'), asStr(j['action']),
        '${asStr(j['subject_type'])} #${asStr(j['subject_id'])}', asDate(j['created_at']));
}
