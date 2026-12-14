import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../data/notification_repository.dart';

IconData _icon(String t) {
  switch (t) {
    case 'schedule': return Icons.calendar_month;
    case 'attendance': return Icons.fingerprint;
    case 'task': return Icons.checklist;
    case 'leave': return Icons.beach_access;
    case 'performance': return Icons.emoji_events;
    default: return Icons.notifications;
  }
}

class NotificationPage extends ConsumerWidget {
  const NotificationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(notificationsProvider);
    final n = ref.read(notificationsProvider.notifier);
    final hasUnread = st.items.any((e) => e.unread);

    Future<void> open(AppNotification x) async {
      try {
        if (x.unread) {
          await ref.read(notificationRepoProvider).read(x.id);
          await n.refresh();
          ref.invalidate(unreadCountProvider);
        }
      } catch (_) {}
      if (x.route != null && context.mounted) context.push(x.route!);
    }

    return Scaffold(
      appBar: crewAppBar('Notifications', actions: [
        if (hasUnread)
          TextButton(
            onPressed: () async {
              try {
                await ref.read(notificationRepoProvider).readAll();
                await n.refresh();
                ref.invalidate(unreadCountProvider);
                if (context.mounted) showSnack(context, 'Semua notifikasi ditandai sudah dibaca');
              } catch (e) {
                if (context.mounted) showSnack(context, errorMessage(e), error: true);
              }
            },
            child: const Text('Tandai semua'),
          ),
      ]),
      body: PagedListView<AppNotification>(
        state: st,
        onRefresh: () async {
          await n.refresh();
          ref.invalidate(unreadCountProvider);
        },
        onLoadMore: n.loadMore,
        empty: const EmptyState(icon: Icons.notifications_none, title: 'Belum ada notifikasi', message: 'Pemberitahuan jadwal, tugas, dan pengajuan akan muncul di sini.'),
        itemBuilder: (c, x) => _Grouped(
          prev: () {
            final i = st.items.indexOf(x);
            return i > 0 ? st.items[i - 1] : null;
          }(),
          item: x,
          child: AppCard(
          onTap: () => open(x),
          color: x.unread ? AppColors.primaryLight.withOpacity(0.35) : AppColors.surface,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: x.unread ? AppColors.primaryLight : AppColors.neutralLight, borderRadius: BorderRadius.circular(12)),
              child: Icon(_icon(x.type), size: 20, color: x.unread ? AppColors.primary : AppColors.textSecondary),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(x.title, style: AppText.bodySemi)),
                if (x.unread) Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
              ]),
              const SizedBox(height: 2),
              Text(x.body, style: AppText.secondary),
              const SizedBox(height: 6),
              Text(Fmt.relative(x.createdAt), style: AppText.muted),
            ])),
          ]),
        ),
        ),
      ),
    );
  }
}

String _group(DateTime? d) {
  if (d == null) return 'Sebelumnya';
  final now = DateTime.now();
  final diff = DateTime(now.year, now.month, now.day).difference(DateTime(d.year, d.month, d.day)).inDays;
  if (diff <= 0) return 'Hari ini';
  if (diff == 1) return 'Kemarin';
  return 'Sebelumnya';
}

class _Grouped extends StatelessWidget {
  final AppNotification? prev;
  final AppNotification item;
  final Widget child;
  const _Grouped({required this.prev, required this.item, required this.child});
  @override
  Widget build(BuildContext context) {
    final g = _group(item.createdAt);
    final showHeader = prev == null || _group(prev!.createdAt) != g;
    if (!showHeader) return child;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(4, 4, 0, 10), child: Text(g.toUpperCase(), style: AppText.captionMedium.copyWith(letterSpacing: 0.6, color: AppColors.textMuted))),
      child,
    ]);
  }
}

/// Tombol lonceng (kotak putih membulat) dengan titik/badge notifikasi belum dibaca.
class BellButton extends ConsumerWidget {
  final bool light;
  const BellButton({super.key, this.light = false});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(unreadCountProvider).value ?? 0;
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Semantics(
        button: true,
        label: 'Notifikasi',
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.border)),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () async {
              await context.push('/notifications');
              ref.invalidate(unreadCountProvider);
            },
            child: SizedBox(
              width: 42,
              height: 42,
              child: Stack(alignment: Alignment.center, children: [
                const Icon(Icons.notifications_none_rounded, color: AppColors.navy, size: 22),
                if (n > 0)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 10, minHeight: 10),
                      padding: n > 9 ? const EdgeInsets.symmetric(horizontal: 4) : EdgeInsets.zero,
                      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white, width: 1.5)),
                      child: n > 9 ? Text('9+', style: AppText.muted.copyWith(color: Colors.white, fontSize: 9)) : null,
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
