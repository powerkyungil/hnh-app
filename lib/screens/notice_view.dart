import 'package:flutter/material.dart';
import '../data/api.dart';
import '../data/notice.dart';
import '../theme/tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_loader.dart';
import '../widgets/app_parts.dart';
import 'ceo/notice_create_screen.dart';

/// 공지 목록. 사장에게만 등록과 삭제가 보인다.
class NoticeView extends StatefulWidget {
  final bool canEdit;
  const NoticeView({super.key, this.canEdit = false});

  @override
  State<NoticeView> createState() => _NoticeViewState();
}

class _NoticeViewState extends State<NoticeView> {
  int? _expandedId;

  /// 첫 쪽 다음에 이어서 받은 공지. 첫 쪽을 다시 불러오면 비운다.
  List<Notice> _more = [];
  bool _hasMore = false;
  bool _isLoadingMore = false;
  Object? _moreError;
  int _generation = 0;

  /// 바뀌면 목록을 처음부터 새로 만든다.
  int _listKey = 0;

  Future<List<Notice>> _loadFirst(Api api) async {
    final generation = ++_generation;
    final page = await api.notices();
    if (generation == _generation) {
      _more = [];
      _hasMore = page.hasMore;
      _isLoadingMore = false;
      _moreError = null;
    }
    return page.notices;
  }

  Future<void> _loadMore(int before) async {
    if (!mounted || _isLoadingMore || _moreError != null) return;
    final generation = _generation;
    _isLoadingMore = true;
    try {
      final page = await ApiScope.of(context).notices(before: before);
      if (!mounted || generation != _generation) return;
      setState(() {
        _more = [..._more, ...page.notices];
        _hasMore = page.hasMore;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() => _moreError = error);
    } finally {
      _isLoadingMore = false;
    }
  }

  Future<void> _create() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const NoticeCreateScreen()),
    );
    if (!mounted || created != true) return;
    setState(() => _listKey++);
    showAppMessage(context, '새 공지가 등록되었습니다.');
  }

  void _delete(Notice notice, Future<void> Function() reload) => showDeleteDialog(
        context,
        title: '공지 삭제',
        message: '이 공지사항을 정말 삭제하시겠습니까?\n삭제 후에는 복구할 수 없습니다.',
        onDelete: () async {
          String message = '공지가 삭제되었습니다.';
          try {
            await ApiScope.of(context).deleteNotice(notice.id);
          } catch (error) {
            message = errorText(error);
          }
          await reload();
          if (mounted) showAppMessage(context, message);
        },
      );

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.page, 16, AppSizes.page, 16),
            child: Row(
              children: [
                Expanded(child: Semantics(header: true, child: Text('공지사항', style: AppText.title))),
                if (widget.canEdit)
                  AppButton('공지 등록', icon: AppIcons.plus, color: AppColors.work, onPressed: _create),
              ],
            ),
          ),
          Expanded(
            child: AppLoader<List<Notice>>(key: ValueKey(_listKey), load: _loadFirst, builder: _list),
          ),
        ],
      );

  Widget _list(BuildContext context, List<Notice> first, Future<void> Function() reload) {
    final notices = [...first, ..._more];
    if (notices.isEmpty) {
      return AppRefresh(
        onRefresh: reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(48),
          children: [Text('등록된 공지사항이 없습니다.', textAlign: TextAlign.center, style: AppText.caption)],
        ),
      );
    }
    return AppRefresh(
      onRefresh: reload,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppSizes.page, 0, AppSizes.page, 28),
        itemCount: notices.length + (_hasMore ? 1 : 0),
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == notices.length) return _footer(notices.last.id);
          final notice = notices[index];
          final isExpanded = _expandedId == notice.id;
          return AppExpandable(
            title: notice.title,
            subtitle: notice.date,
            monoSubtitle: true,
            expanded: isExpanded,
            onToggle: () => setState(() => _expandedId = isExpanded ? null : notice.id),
            onDelete: widget.canEdit ? () => _delete(notice, reload) : null,
            details: [Text(notice.content, style: AppText.body)],
          );
        },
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
