import 'package:flutter/material.dart';
import '../theme/tokens.dart';
import 'app_button.dart';
import 'app_icon.dart';

/// 하루씩 이동하거나 날짜를 골라 조회 날짜를 바꾼다.
class DateBar extends StatelessWidget {
  final DateTime date;
  final ValueChanged<DateTime> onChanged;
  const DateBar({super.key, required this.date, required this.onChanged});

  Future<void> _pick(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != date) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) => Row(
        children: [
          AppIconButton(
            AppIcons.left,
            label: '이전 날',
            onPressed: () => onChanged(DateTime(date.year, date.month, date.day - 1)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: AppPressable(
              onPressed: () => _pick(context),
              shadow: false,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppIcon(AppIcons.calendar, size: 18),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text('${date.year}년 ${date.month}월 ${date.day}일', style: AppText.strong),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          AppIconButton(
            AppIcons.right,
            label: '다음 날',
            onPressed: () => onChanged(DateTime(date.year, date.month, date.day + 1)),
          ),
        ],
      );
}
