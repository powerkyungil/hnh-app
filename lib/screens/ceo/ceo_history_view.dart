import 'package:flutter/material.dart';
import '../../data/attendance.dart';
import '../../data/employee.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/app_parts.dart';
import '../../widgets/date_bar.dart';

class CeoHistoryView extends StatefulWidget {
  const CeoHistoryView({super.key});

  @override
  State<CeoHistoryView> createState() => _CeoHistoryViewState();
}

class _CeoHistoryViewState extends State<CeoHistoryView> {
  DateTime _selectedDate = koreaNow();

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(AppSizes.page, 16, AppSizes.page, 28),
        children: [
          Semantics(header: true, child: Text('직원 기록', style: AppText.title)),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSizes.phoneWidth),
              child: DateBar(
                date: _selectedDate,
                onChanged: (date) => setState(() => _selectedDate = date),
              ),
            ),
          ),
          const SizedBox(height: 16),
          AppLoader<List<Employee>>(
            key: ValueKey(dateKey(_selectedDate)),
            load: (api) => api.employeesOn(_selectedDate),
            builder: (context, employees, _) => AppTable(
              minWidth: 350,
              columns: const ['이름', '출근 - 퇴근', '상태'],
              flex: const [26, 42, 32],
              emptyText: '아직 가입한 직원이 없어요',
              rows: [
                for (final e in employees)
                  [
                    Text(e.name, style: AppText.strong),
                    Text(
                      '${clockText(e.day?.start)} - ${clockText(e.day?.end)}',
                      style: AppText.mono(14),
                    ),
                    _badge(e.day),
                  ],
              ],
            ),
          ),
        ],
      );

  Widget _badge(WorkDay? day) => switch (day) {
        null => const AppBadge('기록 없음', color: AppColors.panel),
        WorkDay(missingCheckout: true) => const AppBadge('퇴근 누락', color: AppColors.absent),
        WorkDay(late: true) => const AppBadge('지각', color: AppColors.wait),
        _ => const AppBadge('정상출근', color: AppColors.work),
      };
}
