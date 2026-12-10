import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config/env.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_status_badge.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';

/// Honest placeholder used until a module is implemented in a later sprint.
///
/// It never displays fake business data.
class ModulePlaceholderPage extends ConsumerWidget {
  const ModulePlaceholderPage({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    this.showSessionInfo = false,
    this.showLogout = false,
  });

  final String title;
  final String description;
  final IconData icon;
  final bool showSessionInfo;
  final bool showLogout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xl,
            AppSpacing.page,
            AppSpacing.xxxxl,
          ),
          children: [
            const SizedBox(height: AppSpacing.xxl),
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(AppRadius.largeCard),
                ),
                child: Icon(icon, size: 32, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.heading2,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              description,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySecondary,
            ),
            if (showSessionInfo && user != null) ...[
              const SizedBox(height: AppSpacing.xxl),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            user.name,
                            style: AppTextStyles.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        AppStatusBadge(
                          label: user.role.label,
                          tone: AppBadgeTone.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(user.email, style: AppTextStyles.caption),
                    const Divider(height: AppSpacing.xxl),
                    _InfoRow(label: 'Lingkungan', value: Env.environment.label),
                    const SizedBox(height: AppSpacing.sm),
                    _InfoRow(
                      label: 'Data dummy',
                      value: Env.useDevFixtures ? 'Aktif' : 'Nonaktif',
                      highlight: Env.useDevFixtures,
                    ),
                  ],
                ),
              ),
            ],
            if (showLogout) ...[
              const SizedBox(height: AppSpacing.xxl),
              AppButton(
                label: 'Keluar',
                icon: Icons.logout_rounded,
                variant: AppButtonVariant.danger,
                onPressed: () => _logout(context, ref),
              ),
            ],
          ],
        ),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: AppTextStyles.caption),
        const Spacer(),
        Text(
          value,
          style: AppTextStyles.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: highlight ? AppColors.success : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
