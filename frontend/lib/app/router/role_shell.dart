import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/auth_providers.dart';
import 'role_navigation.dart';

/// Shell that renders the role-aware bottom navigation around module pages.
class RoleShell extends ConsumerWidget {
  const RoleShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    if (user == null) return child;

    final items = bottomNavigationFor(user.role);
    final location = GoRouterState.of(context).matchedLocation;

    var index = items.indexWhere(
      (item) => location == item.path || location.startsWith('${item.path}/'),
    );
    if (index < 0) index = 0;

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (destinationIndex) {
          final item = items[destinationIndex];
          if (location != item.path) {
            context.go(item.path);
          }
        },
        destinations: [
          for (final item in items)
            NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.selectedIcon),
              label: item.label,
            ),
        ],
      ),
    );
  }
}
