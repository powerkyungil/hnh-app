import 'package:flutter/material.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_parts.dart';
import 'notice_create_screen.dart';

class CeoNoticeView extends StatefulWidget {
  const CeoNoticeView({super.key});

  @override
  State<CeoNoticeView> createState() => _CeoNoticeViewState();
}

class _CeoNoticeViewState extends State<CeoNoticeView> {
  String? _expandedNoticeId;
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;
  final int _itemsPerPage = 15;

  // Dummy data for notices
  List<Map<String, String>> notices = [];

  @override
  void initState() {
    super.initState();
    _loadMoreData();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200 && !_isLoading) {
        _loadMoreData();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMoreData() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
    });

    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 800));

    // Generate more dummy data
    List<Map<String, String>> newNotices = List.generate(
      _itemsPerPage,
      (index) {
        int noticeIndex = notices.length + index;
        return {
          'id': 'notice_$noticeIndex',
          'title': '공지사항 제목 ${noticeIndex + 1}',
          'date': '2023-10-${(31 - (noticeIndex % 31)).toString().padLeft(2, '0')}',
          'content': '아래는 공지사항의 상세 내용입니다. 이 영역이 확장되어 보이게 되며, 닫기 버튼을 누르면 이 영역이 사라집니다. 여러 줄의 내용이 들어갈 수 있습니다.',
        };
      }
    );

    if (mounted) {
      setState(() {
        notices.addAll(newNotices);
        _isLoading = false;
      });
    }
  }

  void _deleteNotice(String id) => showDeleteDialog(
        context,
        title: '공지 삭제',
        message: '이 공지사항을 정말 삭제하시겠습니까?\n삭제 후에는 복구할 수 없습니다.',
        onDelete: () {
          setState(() {
            notices.removeWhere((notice) => notice['id'] == id);
          });
          showAppMessage(context, '공지가 삭제되었습니다.');
        },
      );

  Future<void> _createNotice() async {
    final newNotice = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NoticeCreateScreen()),
    );
    if (!mounted || newNotice is! Map<String, String>) return;
    setState(() {
      notices.insert(0, {
        'id': 'notice_${DateTime.now().millisecondsSinceEpoch}',
        'title': newNotice['title']!,
        'date': newNotice['date']!,
        'content': newNotice['content']!,
      });
    });
    showAppMessage(context, '새 공지가 등록되었습니다.');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSizes.page, 16, AppSizes.page, 16),
          child: Row(
            children: [
              Expanded(child: Semantics(header: true, child: Text('공지사항', style: AppText.title))),
              AppButton('공지 등록', icon: AppIcons.plus, color: AppColors.work, onPressed: _createNotice),
            ],
          ),
        ),
        Expanded(
          child: notices.isEmpty
              ? (_isLoading
                  ? const AppLoading()
                  : Center(child: Text('등록된 공지사항이 없습니다.', style: AppText.caption)))
              : ListView.separated(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(AppSizes.page, 0, AppSizes.page, 28),
                  itemCount: notices.length + (_isLoading ? 1 : 0),
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    if (index == notices.length) return const AppLoading();
                    final notice = notices[index];
                    final isExpanded = _expandedNoticeId == notice['id'];
                    return AppExpandable(
                      title: notice['title']!,
                      subtitle: notice['date']!,
                      monoSubtitle: true,
                      expanded: isExpanded,
                      onToggle: () => setState(() {
                        _expandedNoticeId = isExpanded ? null : notice['id'];
                      }),
                      onDelete: () => _deleteNotice(notice['id']!),
                      details: [Text(notice['content']!, style: AppText.body)],
                    );
                  },
                ),
        ),
      ],
    );
  }
}
