import 'package:flutter/material.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_parts.dart';

class EmployeeNoticeView extends StatefulWidget {
  const EmployeeNoticeView({super.key});

  @override
  State<EmployeeNoticeView> createState() => _EmployeeNoticeViewState();
}

class _EmployeeNoticeViewState extends State<EmployeeNoticeView> {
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

  @override
  Widget build(BuildContext context) {
    if (notices.isEmpty) return const AppLoading();
    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(AppSizes.page, 8, AppSizes.page, 28),
      itemCount: notices.length + 1 + (_isLoading ? 1 : 0),
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Semantics(header: true, child: Text('공지사항', style: AppText.title));
        }
        if (index > notices.length) return const AppLoading();
        final notice = notices[index - 1];
        final isExpanded = _expandedNoticeId == notice['id'];
        return AppExpandable(
          title: notice['title']!,
          subtitle: notice['date']!,
          monoSubtitle: true,
          expanded: isExpanded,
          onToggle: () => setState(() {
            _expandedNoticeId = isExpanded ? null : notice['id'];
          }),
          details: [Text(notice['content']!, style: AppText.body)],
        );
      },
    );
  }
}
