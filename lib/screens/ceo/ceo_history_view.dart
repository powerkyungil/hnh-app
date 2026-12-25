import 'package:flutter/material.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_parts.dart';
import '../../widgets/date_bar.dart';

class CeoHistoryView extends StatefulWidget {
  const CeoHistoryView({super.key});

  @override
  State<CeoHistoryView> createState() => _CeoHistoryViewState();
}

class _CeoHistoryViewState extends State<CeoHistoryView> {
  DateTime _selectedDate = DateTime.now();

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
          AppTable(
            minWidth: 350,
            columns: const ['이름', '출근 - 퇴근', '상태'],
            flex: const [26, 42, 32],
            emptyText: '기록이 없어요',
            rows: List.generate(
              15,
              (index) => [
                Text('직원 ${index + 1}', style: AppText.strong),
                Text('08:50 - 18:00', style: AppText.mono(14)),
                const AppBadge('정상출근', color: AppColors.work),
              ],
            ),
          ),
        ],
      );
}
