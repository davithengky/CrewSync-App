import 'package:flutter/material.dart';

import '../../../../app/config/env.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/widgets/app_card.dart';
import '../../data/datasources/demo_accounts.dart';

class DemoAccountsCard extends StatelessWidget {
  const DemoAccountsCard({super.key, required this.onSelected});

  final ValueChanged<DemoAccount> onSelected;

  @override
  Widget build(BuildContext context) {
    if (!Env.useDevFixtures) return const SizedBox.shrink();

    return AppCard(
      backgroundColor: AppColors.warningLight,
      borderColor: AppColors.warning.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.science_outlined,
                size: 18,
                color: AppColors.warning,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Mode development',
                style: AppTextStyles.heading3.copyWith(
                  fontSize: 14,
                  color: AppColors.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Data contoh hanya aktif di build debug dengan flag '
            'USE_DEV_FIXTURES. Repository tetap memakai kontrak API final.',
            style: AppTextStyles.caption.copyWith(color: AppColors.warning),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final account in demoAccounts)
                ActionChip(
                  onPressed: () => onSelected(account),
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: AppColors.warning.withValues(alpha: 0.3),
                  ),
                  label: Text(
                    account.user.role.label,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Password semua akun contoh: password',
            style: AppTextStyles.captionMuted,
          ),
        ],
      ),
    );
  }
}
