import 'package:crewsync/features/auth/data/models/app_user.dart';
import 'package:crewsync/shared/models/role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses profile and nested employee data from /auth/me', () {
    final user = AppUser.fromJson({
      'id': 7,
      'name': 'Rina Wulandari',
      'email': 'rina@crewsync.test',
      'phone': '',
      'role': {'name': 'supervisor'},
      'is_active': 1,
      'employee': {
        'id': 9,
        'employee_code': 'EMP-0009',
        'department': {'name': 'Operations'},
        'position': {'name': 'Store Supervisor'},
        'work_location': {'name': 'Cabang Dago'},
        'supervisor': {'name': 'Andi Pratama'},
        'join_date': '2024-01-15',
        'employment_status': 'active',
      },
    });

    expect(user.id, 7);
    expect(user.name, 'Rina Wulandari');
    expect(user.email, 'rina@crewsync.test');
    expect(user.phone, isNull);
    expect(user.role, UserRole.supervisor);
    expect(user.isActive, isTrue);
    expect(user.employee?.employeeCode, 'EMP-0009');
    expect(user.employee?.department, 'Operations');
    expect(user.employee?.position, 'Store Supervisor');
    expect(user.employee?.workLocation, 'Cabang Dago');
    expect(user.employee?.supervisor, 'Andi Pratama');
    expect(user.employee?.joinDate, DateTime(2024, 1, 15));
    expect(user.employee?.employmentStatus, 'active');
  });

  test('falls back to employee role for unknown role values', () {
    final user = AppUser.fromJson({
      'id': 1,
      'name': 'Unknown',
      'email': 'unknown@crewsync.test',
      'role': 'guest',
    });

    expect(user.role, UserRole.employee);
    expect(user.isActive, isTrue);
  });
}
