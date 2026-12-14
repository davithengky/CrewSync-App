import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../core/network/api_exception.dart';
import '../providers/paged.dart';
import 'app_widgets.dart';

class SkeletonBox extends StatefulWidget {
  final double height;
  final double? width;
  const SkeletonBox({super.key, this.height = 16, this.width});
  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween<double>(begin: 0.45, end: 1).animate(_c),
        child: Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(8)),
        ),
      );
}

class SkeletonList extends StatelessWidget {
  final int count;
  const SkeletonList({super.key, this.count = 5});
  @override
  Widget build(BuildContext context) => Column(
        children: List.generate(
            count,
            (_) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    child: Row(children: [
                      const SkeletonBox(height: 44, width: 44),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                        SkeletonBox(height: 14, width: 160),
                        SizedBox(height: 8),
                        SkeletonBox(height: 12),
                      ])),
                    ]),
                  ),
                )),
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const EmptyState({super.key, this.icon = Icons.inbox_outlined, required this.title, required this.message, this.actionLabel, this.onAction});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Column(children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.primaryLight),
            child: Icon(icon, size: 36, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(title, style: AppText.h3, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(message, style: AppText.secondary, textAlign: TextAlign.center),
          if (actionLabel != null) ...[
            const SizedBox(height: 20),
            PrimaryButton(actionLabel!, onPressed: onAction, expand: false),
          ],
        ]),
      );
}

class ErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;
  const ErrorState({super.key, required this.error, this.onRetry});
  @override
  Widget build(BuildContext context) {
    final offline = error is ApiException && (error as ApiException).isOffline;
    final denied = error is ApiException && (error as ApiException).statusCode == 403;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(shape: BoxShape.circle, color: offline ? AppColors.warningLight : AppColors.dangerLight),
          child: Icon(offline ? Icons.wifi_off : (denied ? Icons.lock_outline : Icons.error_outline),
              size: 36, color: offline ? AppColors.warning : AppColors.danger),
        ),
        const SizedBox(height: 16),
        Text(offline ? 'Tidak ada koneksi' : (denied ? 'Akses ditolak' : 'Terjadi kesalahan'), style: AppText.h3),
        const SizedBox(height: 6),
        Text(errorMessage(error), style: AppText.secondary, textAlign: TextAlign.center),
        if (onRetry != null) ...[
          const SizedBox(height: 20),
          SecondaryButton('Coba lagi', icon: Icons.refresh, onPressed: onRetry, expand: false),
        ],
      ]),
    );
  }
}

/// Membungkus AsyncValue dengan state loading/error standar.
class AsyncView<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;
  final Widget? loading;
  const AsyncView({super.key, required this.value, required this.builder, required this.onRetry, this.loading});
  @override
  Widget build(BuildContext context) => value.when(
        skipLoadingOnReload: true,
        skipLoadingOnRefresh: true,
        data: builder,
        loading: () => loading ?? const Padding(padding: EdgeInsets.all(AppSpace.xl), child: SkeletonList(count: 4)),
        error: (e, _) => ErrorState(error: e, onRetry: onRetry),
      );
}

/// ListView berpaginasi: loading skeleton, empty, error + retry, pull-to-refresh, load more.
class PagedListView<T> extends StatelessWidget {
  final PagedState<T> state;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final Widget Function(BuildContext, T) itemBuilder;
  final Widget empty;
  final Widget? header;
  final EdgeInsets padding;

  const PagedListView({super.key, required this.state, required this.onRefresh, required this.onLoadMore,
      required this.itemBuilder, required this.empty, this.header,
      this.padding = const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.md, AppSpace.pageH, 96)});

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    if (header != null) children.add(header!);
    if (state.loading && state.items.isEmpty) {
      children.add(const SkeletonList());
    } else if (state.error != null && state.items.isEmpty) {
      children.add(ErrorState(error: state.error!, onRetry: onRefresh));
    } else if (state.items.isEmpty) {
      children.add(empty);
    } else {
      for (final it in state.items) {
        children.add(Padding(padding: const EdgeInsets.only(bottom: 12), child: itemBuilder(context, it)));
      }
      if (state.loadingMore) {
        children.add(const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(strokeWidth: 2.5))));
      } else if (state.error != null) {
        children.add(Center(child: TextButton.icon(onPressed: onLoadMore, icon: const Icon(Icons.refresh), label: const Text('Muat ulang'))));
      }
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 300) onLoadMore();
          return false;
        },
        child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: padding, children: children),
      ),
    );
  }
}
