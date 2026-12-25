import 'package:flutter/material.dart';
import '../data/attendance.dart';
import '../data/work_request.dart';
import '../theme/tokens.dart';
import 'app_parts.dart';

/// 신청 한 건. [actions]는 아래쪽에 놓는 버튼이다.
class RequestCard extends StatelessWidget {
  final WorkRequest request;
  final List<Widget> actions;
  const RequestCard({super.key, required this.request, this.actions = const []});

  static String _times(DateTime? start, DateTime? end) =>
      start == null ? '기록 없음' : '${clockText(start)} - ${clockText(end)}';

  @override
  Widget build(BuildContext context) {
    final r = request;
    // 화면 읽기 기능이 카드 전체를 버튼 하나로 읽지 않게 나눈다.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: AppPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    r.employee == null ? r.kind.label : '${r.employee} · ${r.kind.label}',
                    style: AppText.strong.copyWith(fontSize: 16),
                  ),
                ),
                const SizedBox(width: 8),
                AppBadge(
                  r.status.label,
                  color: switch (r.status) {
                    RequestStatus.pending => AppColors.wait,
                    RequestStatus.approved => AppColors.work,
                    RequestStatus.rejected => AppColors.absent,
                  },
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(r.period, style: AppText.mono(14, color: AppColors.inkSoft)),
            if (r.kind == RequestKind.correction) ...[
              const SizedBox(height: 8),
              AppInfoRow('기존', _times(r.oldCheckIn, r.oldCheckOut)),
              AppInfoRow('정정', r.checkOut == null ? '출근만 ${clockText(r.checkIn)}' : _times(r.checkIn, r.checkOut)),
            ],
            if (r.reason.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(r.reason, style: AppText.body),
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(alignment: WrapAlignment.end, spacing: 10, runSpacing: 10, children: actions),
            ],
          ],
        ),
      ),
    );
  }
}
