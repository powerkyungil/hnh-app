import 'package:flutter/material.dart';
import '../../data/api.dart';
import '../../data/work_request.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/app_parts.dart';
import '../../widgets/paged_list.dart';
import '../../widgets/request_card.dart';

class CeoRequestView extends StatefulWidget {
  const CeoRequestView({super.key});

  @override
  State<CeoRequestView> createState() => _CeoRequestViewState();
}

class _CeoRequestViewState extends State<CeoRequestView> {
  bool _pending = true;
  bool _isBusy = false;

  Future<void> _decide(
    WorkRequest request,
    Future<void> Function() reload, {
    required bool approve,
    required String done,
  }) async {
    setState(() => _isBusy = true);
    String message = done;
    try {
      await ApiScope.of(context).decideRequest(request.id, approve: approve);
    } catch (error) {
      message = errorText(error);
    }
    await reload();
    if (!mounted) return;
    setState(() => _isBusy = false);
    showAppMessage(context, message);
  }

  /// 거절과 승인 취소는 되돌릴 수 없어 한 번 더 묻는다.
  void _confirmReject(WorkRequest request, Future<void> Function() reload) {
    final undo = request.status == RequestStatus.approved;
    showDeleteDialog(
      context,
      title: undo ? '승인 취소' : '신청 거절',
      message: '${request.employee}님의 ${request.period} ${request.kind.label}'
          '${undo ? ' 승인을 취소할까요?' : ' 신청을 거절할까요?'}\n되돌리려면 직원이 다시 신청해야 해요.',
      dismissLabel: '닫기',
      confirmLabel: undo ? '승인 취소' : '거절',
      onDelete: () => _decide(request, reload, approve: false, done: undo ? '승인을 취소했어요.' : '신청을 거절했어요.'),
    );
  }

  List<Widget> _actions(WorkRequest request, Future<void> Function() reload) => switch (request.status) {
        RequestStatus.pending => [
            AppButton('거절', onPressed: _isBusy ? null : () => _confirmReject(request, reload)),
            AppButton(
              '승인',
              color: AppColors.work,
              onPressed: _isBusy ? null : () => _decide(request, reload, approve: true, done: '승인했어요.'),
            ),
          ],
        RequestStatus.approved when request.kind != RequestKind.correction => [
            AppButton('승인 취소', onPressed: _isBusy ? null : () => _confirmReject(request, reload)),
          ],
        _ => const [],
      };

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.page, 16, AppSizes.page, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(header: true, child: Text('직원 신청', style: AppText.title)),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final (pending, label) in const [(true, '대기 중'), (false, '처리 완료')])
                      AppPressable(
                        onPressed: () => setState(() => _pending = pending),
                        selected: _pending == pending,
                        strong: _pending == pending,
                        shadow: _pending == pending,
                        color: _pending == pending ? AppColors.select : AppColors.panel,
                        child: Text(label, style: AppText.button),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: PagedList<WorkRequest>(
              key: ValueKey(_pending),
              load: (api, before) => api.companyRequests(pending: _pending, before: before),
              idOf: (request) => request.id,
              emptyText: _pending ? '확인할 신청이 없어요.' : '처리한 신청이 없어요.',
              itemBuilder: (request, reload) =>
                  RequestCard(request: request, actions: _actions(request, reload)),
            ),
          ),
        ],
      );
}
