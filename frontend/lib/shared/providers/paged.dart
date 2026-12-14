import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';

class PagedState<T> {
  final List<T> items;
  final int page, lastPage, total;
  final bool loading, loadingMore;
  final Object? error;
  final Map<String, dynamic> meta;
  const PagedState({
    this.items = const [], this.page = 1, this.lastPage = 1, this.total = 0,
    this.loading = false, this.loadingMore = false, this.error, this.meta = const {},
  });
  bool get hasMore => page < lastPage;
}

/// Notifier list berpaginasi server-side (infinite scroll + pull to refresh).
class PagedNotifier<T> extends StateNotifier<PagedState<T>> {
  final Future<Paged<T>> Function(int page) _fetch;

  PagedNotifier(this._fetch) : super(PagedState<T>(loading: true)) {
    refresh();
  }

  PagedState<T> _keep({bool loading = false, bool loadingMore = false, Object? error}) => PagedState<T>(
      items: state.items, page: state.page, lastPage: state.lastPage, total: state.total,
      meta: state.meta, loading: loading, loadingMore: loadingMore, error: error);

  Future<void> refresh() async {
    state = _keep(loading: state.items.isEmpty);
    try {
      final r = await _fetch(1);
      if (!mounted) return;
      state = PagedState<T>(items: r.items, page: r.page, lastPage: r.lastPage, total: r.total, meta: r.meta);
    } catch (e) {
      if (!mounted) return;
      state = _keep(error: e);
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.loadingMore || state.loading) return;
    state = _keep(loadingMore: true);
    try {
      final r = await _fetch(state.page + 1);
      if (!mounted) return;
      state = PagedState<T>(items: [...state.items, ...r.items], page: r.page, lastPage: r.lastPage, total: r.total, meta: r.meta);
    } catch (e) {
      if (!mounted) return;
      state = _keep(error: e);
    }
  }
}
