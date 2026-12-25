import 'package:flutter/material.dart';
import '../data/api.dart';
import '../data/notice.dart';
import '../theme/tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_loader.dart';
import '../widgets/app_parts.dart';
import '../widgets/paged_list.dart';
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

  /// 바뀌면 목록을 처음부터 새로 만든다.
  int _listKey = 0;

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
            child: PagedList<Notice>(
              key: ValueKey(_listKey),
              load: (api, before) => api.notices(before: before),
              idOf: (notice) => notice.id,
              emptyText: '등록된 공지사항이 없습니다.',
              itemBuilder: _item,
            ),
          ),
        ],
      );

  Widget _item(Notice notice, Future<void> Function() reload) {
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
  }
}
