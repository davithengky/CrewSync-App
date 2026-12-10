/// CrewSync roles. Values match the backend role names.
enum UserRole {
  owner,
  hr,
  supervisor,
  employee;

  static UserRole fromApi(Object? value) {
    final Object? raw = value is Map ? (value['name'] ?? value['slug']) : value;
    return switch (raw?.toString().toLowerCase().trim()) {
      'owner' => UserRole.owner,
      'hr' || 'admin' || 'hr_admin' => UserRole.hr,
      'supervisor' || 'leader' || 'team_leader' => UserRole.supervisor,
      _ => UserRole.employee,
    };
  }

  String get apiValue => name;

  String get label => switch (this) {
    UserRole.owner => 'Owner',
    UserRole.hr => 'HR / Admin',
    UserRole.supervisor => 'Supervisor',
    UserRole.employee => 'Employee',
  };

  String get shortLabel => switch (this) {
    UserRole.owner => 'Owner',
    UserRole.hr => 'HR',
    UserRole.supervisor => 'Supervisor',
    UserRole.employee => 'Employee',
  };

  bool get isManagement => this == UserRole.owner || this == UserRole.hr;
}
