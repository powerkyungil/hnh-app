import 'package:flutter/material.dart' hide Page;
import '../data/api.dart';
import '../data/page.dart';
import '../theme/tokens.dart';
import 'app_loader.dart';
import 'app_parts.dart';

/// 최신순 목록. 끝에 가까워지면 다음 쪽을 이어서 불러온다.
/// 처음부터 새로 만들려면 key를 바꾼다.
class PagedList<T> extends StatefulWidget {
  /// before는 마지막 항목의 id이다. 첫 쪽이면 null이다.
  final Future<Page<T>> Function(Api api, int? before) load;
  final int Function(T item) idOf;
  final Widget Function(T item, Future<void> Function() reload) itemBuilder;
  final String emptyText;

  const PagedList({
    super.key,
    required this.load,
    required this.idOf,
    required this.itemBuilder,
    required this.emptyText,
  });

  @override
  State<PagedList<T>> createState() => _PagedListState<T>();
}

class _PagedListState<T> extends State<PagedList<T>> {
  /// 첫 쪽 다음에 이어서 받은 항목. 첫 쪽을 다시 불러오면 비운다.
  List<T> _more = [];
  bool _hasMore = false;
  bool _isLoadingMore = false;
  Object? _moreError;
  int _generation = 0;

  Future<List<T>> _loadFirst(Api api) async {
    final generation = ++_generation;
    final page = await widget.load(api, null);
    if (generation == _generation) {
      _more = [];
      _hasMore = page.hasMore;
      _moreError = null;
    }
    return page.items;
  }

  Future<void> _loadMore(int before) async {
    if (!mounted || _isLoadingMore || _moreError != null) return;
    final generation = _generation;
    _isLoadingMore = true;
    try {
      final page = await widget.load(ApiScope.of(context), before);
      if (!mounted || generation != _generation) return;
      setState(() {
        _more = [..._more, ...page.items];
        _hasMore = page.hasMore;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() => _moreError = error);
    } finally {
      _isLoadingMore = false;
    }
  }

  @override
  Widget build(BuildContext context) => AppLoader<List<T>>(load: _loadFirst, builder: _list);

  Widget _list(BuildContext context, List<T> first, Future<void> Function() reload) {
    final items = [...first, ..._more];
    return AppRefresh(
      onRefresh: reload,
      child: items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(48),
              children: [Text(widget.emptyText, textAlign: TextAlign.center, style: AppText.caption)],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(AppSizes.page, 0, AppSizes.page, 28),
              itemCount: items.length + (_hasMore ? 1 : 0),
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) => index == items.length
                  ? _footer(widget.idOf(items.last))
                  : widget.itemBuilder(items[index], reload),
            ),
    );
  }

  /// 목록 끝이 화면에 가까워지면 만들어지므로, 이때 다음 쪽을 부른다.
  Widget _footer(int lastId) {
    if (_moreError case final error?) {
      return AppRetry(
        message: errorText(error),
        onRetry: () => setState(() => _moreError = null),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMore(lastId));
    return const AppLoading();
  }
}
