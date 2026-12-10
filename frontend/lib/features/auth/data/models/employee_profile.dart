class EmployeeProfile {
  const EmployeeProfile({
    required this.id,
    required this.employeeCode,
    this.department,
    this.position,
    this.workLocation,
    this.supervisor,
    this.joinDate,
    this.employmentStatus,
  });

  final int id;
  final String employeeCode;
  final String? department;
  final String? position;
  final String? workLocation;
  final String? supervisor;
  final DateTime? joinDate;
  final String? employmentStatus;

  factory EmployeeProfile.fromJson(Map<String, dynamic> json) {
    return EmployeeProfile(
      id: _asInt(json['id']),
      employeeCode: (json['employee_code'] ?? json['employeeCode'] ?? '')
          .toString(),
      department: _nameOf(json['department'] ?? json['department_name']),
      position: _nameOf(json['position'] ?? json['position_name']),
      workLocation: _nameOf(
        json['work_location'] ?? json['work_location_name'],
      ),
      supervisor: _nameOf(json['supervisor'] ?? json['supervisor_name']),
      joinDate: _parseDate(json['join_date'] ?? json['joinDate']),
      employmentStatus: (json['employment_status'] ?? json['employmentStatus'])
          ?.toString(),
    );
  }

  static String? _nameOf(Object? value) {
    if (value == null) return null;
    if (value is Map) {
      final name = value['name'];
      return name?.toString();
    }
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
