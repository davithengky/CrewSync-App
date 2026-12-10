import 'package:crewsync/app/router/route_access.dart';
import 'package:crewsync/app/router/route_paths.dart';
import 'package:crewsync/shared/models/role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('dashboardFor', () {
    test('maps each role to its own dashboard', () {
      expect(
        RoutePaths.dashboardFor(UserRole.owner),
        RoutePaths.ownerDashboard,
      );
      expect(RoutePaths.dashboardFor(UserRole.hr), RoutePaths.hrDashboard);
      expect(
        RoutePaths.dashboardFor(UserRole.supervisor),
        RoutePaths.supervisorDashboard,
      );
      expect(
        RoutePaths.dashboardFor(UserRole.employee),
        RoutePaths.employeeDashboard,
      );
    });
  });

  group('rolesFor', () {
    test('restricts each dashboard to its role', () {
      expect(RouteAccess.rolesFor(RoutePaths.ownerDashboard), {UserRole.owner});
      expect(RouteAccess.rolesFor(RoutePaths.hrDashboard), {UserRole.hr});
      expect(RouteAccess.rolesFor(RoutePaths.supervisorDashboard), {
        UserRole.supervisor,
      });
      expect(RouteAccess.rolesFor(RoutePaths.employeeDashboard), {
        UserRole.employee,
      });
    });

    test('keeps management screens for owner and HR only', () {
      expect(RouteAccess.rolesFor(RoutePaths.employees), {
        UserRole.owner,
        UserRole.hr,
      });
      expect(RouteAccess.rolesFor(RoutePaths.departments), {
        UserRole.owner,
        UserRole.hr,
      });
    });

    test('restricts team to supervisor and users to owner', () {
      expect(RouteAccess.rolesFor(RoutePaths.team), {UserRole.supervisor});
      expect(RouteAccess.rolesFor(RoutePaths.users), {UserRole.owner});
    });

    test('matches nested paths by prefix', () {
      expect(RouteAccess.rolesFor('${RoutePaths.ownerDashboard}/detail'), {
        UserRole.owner,
      });
    });

    test('returns null for unknown paths', () {
      expect(RouteAccess.rolesFor('/app/unknown'), isNull);
    });
  });
}
