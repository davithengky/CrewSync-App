import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/config/env.dart';
import '../../app/router/role_navigation.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';
import '../../core/widgets/app_dialog.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';

/// Reusable shell that wraps module pages with a consistent app layout.
///
/// Contains:
/// - AppBar with title, notification icon, and profile menu
/// - Page content (scaffold body)
/// - Bottom navigation (optional)
/// - Drawer for additional menu items
class AppLayoutShell extends ConsumerWidget {
  const AppLayoutShell({
    super.key,
    required this.title,
    required this.child,
    this.showBottomNav = true,
    this.showDrawer = false,
    this.floatingActionButton,
  });

  final String title;
  final Widget child;
  final bool showBottomNav;
  final bool showDrawer;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: AppColors.backgroundElevated,
        elevation: 0.5,
        actions: [
          // Notification icon
          IconButton(
            icon: Badge(
              isLabelVisible: false,
              child: const Icon(Icons.notifications_outlined),
            ),
            onPressed: () => _showNotifications(context),
          ),
          // Profile/avatar
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.primaryLight,
              child: Text(
                user?.name.split(' ').map((n) => n[0]).join('') ?? 'U',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(child: child),
      bottomNavigationBar: showBottomNav
          ? _buildBottomNavigation(context, ref)
          : null,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      drawer: showDrawer ? _buildDrawer(context, ref) : null,
    );
  }

  Widget _buildBottomNavigation(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    if (user == null) return const SizedBox.shrink();

    final items = bottomNavigationFor(user.role);
    final location = GoRouterState.of(context).matchedLocation;

    var index = items.indexWhere(
      (item) => location == item.path || location.startsWith('${item.path}/'),
    );
    if (index < 0) index = 0;

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: NavigationBar(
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

  Widget? _buildDrawer(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    if (user == null) return null;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: AppColors.primaryLight),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    user.name.split(' ').map((n) => n[0]).join(''),
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  user.name,
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  user.email,
                  style: AppTextStyles.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Chip(
                  label: Text(user.role.label),
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  labelStyle: AppTextStyles.caption.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          // Add role-specific drawer items here in future sprints
          ListTile(
            leading: const Icon(Icons.info_outline_rounded),
            title: const Text('Tentang Aplikasi'),
            onTap: () => _showAboutDialog(context),
          ),
          ListTile(
            leading: const Icon(Icons.logout_rounded),
            title: const Text('Keluar'),
            textColor: AppColors.error,
            iconColor: AppColors.error,
            onTap: () => _logout(context, ref),
          ),
        ],
      ),
    );
  }

  void _showNotifications(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Fitur notifikasi akan tersedia di Sprint berikutnya',
        ),
        action: SnackBarAction(label: 'OK', onPressed: () {}),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('CrewSync'),
        content: Text(
          'Versi: 1.0.0 (Sprint 2)\n'
          'Lingkungan: ${Env.environment.label}\n'
          'Data dummy: ${Env.useDevFixtures ? "Aktif" : "Nonaktif"}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Keluar dari akun?',
      message: 'Anda perlu masuk kembali untuk mengakses aplikasi.',
      confirmLabel: 'Keluar',
      isDanger: true,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(authControllerProvider.notifier).logout();
  }
}
