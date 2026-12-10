import '../../../../shared/models/role.dart';
import 'employee_profile.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.isActive = true,
    this.employee,
  });

  final int id;
  final String name;
  final String email;
  final String? phone;
  final UserRole role;
  final bool isActive;
  final EmployeeProfile? employee;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final employeeRaw = json['employee'] ?? json['employee_profile'];
    EmployeeProfile? employee;
    if (employeeRaw is Map) {
      employee = EmployeeProfile.fromJson(
        Map<String, dynamic>.from(employeeRaw),
      );
    }

    return AppUser(
      id: _asInt(json['id']),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: _emptyToNull(json['phone']?.toString()),
      role: UserRole.fromApi(json['role'] ?? json['role_name']),
      isActive: _asBool(json['is_active']),
      employee: employee,
    );
  }

  AppUser copyWith({String? name, String? phone}) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email,
      phone: phone ?? this.phone,
      role: role,
      isActive: isActive,
      employee: employee,
    );
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static bool _asBool(Object? value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    return value?.toString().toLowerCase() != 'false';
  }

  static String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
