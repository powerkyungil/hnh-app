import 'package:flutter/material.dart';
import '../../data/api.dart';
import '../../data/work_request.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/app_parts.dart';
import '../../widgets/paged_list.dart';
import '../../widgets/request_card.dart';
import 'request_create_screen.dart';

class EmployeeRequestView extends StatefulWidget {
  const EmployeeRequestView({super.key});

  @override
  State<EmployeeRequestView> createState() => _EmployeeRequestViewState();
}

class _EmployeeRequestViewState extends State<EmployeeRequestView> {
  /// 바뀌면 목록을 처음부터 새로 만든다.
  int _listKey = 0;

  Future<void> _create() async {
    if (await openRequestForm(context) && mounted) setState(() => _listKey++);
  }

  void _cancel(WorkRequest request, Future<void> Function() reload) => showDeleteDialog(
        context,
        title: '신청 취소',
        message: '${request.period} ${request.kind.label} 신청을 취소할까요?',
        dismissLabel: '닫기',
        confirmLabel: '신청 취소',
        onDelete: () async {
          String message = '신청을 취소했어요.';
          try {
            await ApiScope.of(context).cancelRequest(request.id);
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
                Expanded(child: Semantics(header: true, child: Text('내 신청', style: AppText.title))),
                AppButton('새 신청', icon: AppIcons.plus, color: AppColors.work, onPressed: _create),
              ],
            ),
          ),
          Expanded(
            child: PagedList<WorkRequest>(
              key: ValueKey(_listKey),
              load: (api, before) => api.requests(before: before),
              idOf: (request) => request.id,
              emptyText: '신청한 내역이 없어요.\n연차, 반차, 외근, 기록 정정을 신청할 수 있어요.',
              itemBuilder: (request, reload) => RequestCard(
                request: request,
                actions: [
                  if (request.status == RequestStatus.pending)
                    AppButton('신청 취소', onPressed: () => _cancel(request, reload)),
                ],
              ),
            ),
          ),
        ],
      );
}
