import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/paged.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/state_widgets.dart';

final auditProvider = StateNotifierProvider.autoDispose<PagedNotifier<AuditLog>, PagedState<AuditLog>>((ref) {
  final api = ref.watch(apiProvider);
  return PagedNotifier((p) async {
    final r = await api.get('/audit-logs', query: {'page': p, 'per_page': 20});
    return Paged.from(r.data, r.meta, AuditLog.fromJson);
  });
});

class AuditPage extends ConsumerWidget {
  const AuditPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(auditProvider);
    final n = ref.read(auditProvider.notifier);
    return Scaffold(
      appBar: crewAppBar('Audit Logs'),
      body: PagedListView<AuditLog>(
        state: st,
        onRefresh: n.refresh,
        onLoadMore: n.loadMore,
        empty: const EmptyState(icon: Icons.history, title: 'Belum ada aktivitas', message: 'Aktivitas penting akan tercatat di sini.'),
        itemBuilder: (c, a) => AppCard(
          child: Row(children: [
            const Icon(Icons.history, color: AppColors.textMuted),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.action, style: AppText.bodySemi),
              Text('${a.actor} • ${a.subject}', style: AppText.secondary),
            ])),
            Text(Fmt.relative(a.createdAt), style: AppText.muted),
          ]),
        ),
      ),
    );
  }
}
