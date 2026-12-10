import '../../../../shared/models/role.dart';
import '../models/app_user.dart';
import '../models/employee_profile.dart';

class DemoAccount {
  const DemoAccount({required this.user, this.password = 'password'});

  final AppUser user;
  final String password;
}

/// Development-only accounts used when `--dart-define=USE_DEV_FIXTURES=true`.
const List<DemoAccount> demoAccounts = [
  DemoAccount(
    user: AppUser(
      id: 1,
      name: 'Budi Santoso',
      email: 'owner@crewsync.test',
      phone: '081200000001',
      role: UserRole.owner,
      employee: EmployeeProfile(
        id: 1,
        employeeCode: 'EMP-0001',
        department: 'Management',
        position: 'Owner',
        workLocation: 'Head Office',
      ),
    ),
  ),
  DemoAccount(
    user: AppUser(
      id: 2,
      name: 'Siti Rahma',
      email: 'hr@crewsync.test',
      phone: '081200000002',
      role: UserRole.hr,
      employee: EmployeeProfile(
        id: 2,
        employeeCode: 'EMP-0002',
        department: 'Human Resources',
        position: 'HR Administrator',
        workLocation: 'Head Office',
      ),
    ),
  ),
  DemoAccount(
    user: AppUser(
      id: 3,
      name: 'Andi Pratama',
      email: 'supervisor@crewsync.test',
      phone: '081200000003',
      role: UserRole.supervisor,
      employee: EmployeeProfile(
        id: 3,
        employeeCode: 'EMP-0003',
        department: 'Operations',
        position: 'Store Supervisor',
        workLocation: 'Cabang Dago',
      ),
    ),
  ),
  DemoAccount(
    user: AppUser(
      id: 4,
      name: 'Rina Wulandari',
      email: 'employee@crewsync.test',
      phone: '081200000004',
      role: UserRole.employee,
      employee: EmployeeProfile(
        id: 4,
        employeeCode: 'EMP-0004',
        department: 'Operations',
        position: 'Store Associate',
        workLocation: 'Cabang Dago',
        supervisor: 'Andi Pratama',
      ),
    ),
  ),
];
