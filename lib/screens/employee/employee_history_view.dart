import 'package:flutter/material.dart';
import '../../data/attendance.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_parts.dart';
import '../../widgets/date_bar.dart';

class EmployeeHistoryView extends StatefulWidget {
  final Attendance attendance;
  const EmployeeHistoryView({super.key, required this.attendance});

  @override
  State<EmployeeHistoryView> createState() => _EmployeeHistoryViewState();
}

class _EmployeeHistoryViewState extends State<EmployeeHistoryView> {
  DateTime _selectedDate = DateTime.now();

  void _select(DateTime date) => setState(() => _selectedDate = date);

  void _moveMonth(int delta) {
    final first = DateTime(_selectedDate.year, _selectedDate.month + delta);
    final lastDay = DateTime(first.year, first.month + 1, 0).day;
    _select(DateTime(first.year, first.month, _selectedDate.day.clamp(1, lastDay)));
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final month = _selectedDate.month;
    final days = [
      for (var d = DateTime(_selectedDate.year, month);
          d.month == month;
          d = DateTime(d.year, d.month, d.day + 1))
        d,
    ];
    final records = {for (final d in days) d: widget.attendance.dayOf(d, now)};
    int count(bool Function(WorkDay day) test) =>
        records.values.whereType<WorkDay>().where(test).length;

    // 고른 날짜에서 가까운 순서로 최근 근무 4일
    final recent = <(DateTime, WorkDay)>[];
    for (var i = 0; i < 31 && recent.length < 4; i++) {
      final d = DateTime(_selectedDate.year, month, _selectedDate.day - i);
      final record = widget.attendance.dayOf(d, now);
      if (record?.start != null) recent.add((d, record!));
    }
    final selected = widget.attendance.dayOf(_selectedDate, now);

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSizes.page, 8, AppSizes.page, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${_selectedDate.year}', style: AppText.mono(14, color: AppColors.inkSoft)),
                  Semantics(header: true, child: Text('$month월 근무 기록', style: AppText.title)),
                ],
              ),
            ),
            AppIconButton(AppIcons.left, label: '이전 달', onPressed: () => _moveMonth(-1)),
            const SizedBox(width: 8),
            AppIconButton(AppIcons.right, label: '다음 달', onPressed: () => _moveMonth(1)),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppBadge('근무 ${count((d) => d.start != null)}일', color: AppColors.work),
            AppBadge('지각 ${count((d) => d.mark == DayMark.late)}회', color: AppColors.wait),
            AppBadge('연차 ${count((d) => d.mark == DayMark.leave)}일', color: AppColors.select),
          ],
        ),
        const SizedBox(height: 14),
        _MonthCalendar(records: records, selected: _selectedDate, now: now, onSelect: _select),
        const SizedBox(height: 20),
        DateBar(date: _selectedDate, onChanged: _select),
        const SizedBox(height: 10),
        AppPanel(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$month월 ${_selectedDate.day}일 출근기록', style: AppText.strong),
                    const SizedBox(height: 2),
                    Text(
                      selected == null
                          ? '기록이 없어요'
                          : '${clockText(selected.start)} - ${clockText(selected.end)}',
                      style: selected == null
                          ? AppText.caption
                          : AppText.mono(14, color: AppColors.inkSoft),
                    ),
                  ],
                ),
              ),
              if (selected != null) Text(hoursText(selected.worked(now)), style: AppText.mono(19)),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text('최근 근무', style: AppText.heading),
        for (final (date, record) in recent)
          Container(
            constraints: const BoxConstraints(minHeight: 52),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                Expanded(child: Text('${date.day}일 ${weekdayOf(date)}', style: AppText.body)),
                Text(
                  '${clockText(record.start)} → ${clockText(record.end)}',
                  style: AppText.mono(14, color: AppColors.inkSoft),
                ),
                Expanded(
                  child: Text(
                    hoursText(record.worked(now)),
                    textAlign: TextAlign.end,
                    style: AppText.mono(16),
                  ),
                ),
              ],
            ),
          ),
        if (recent.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text('기록이 없어요', style: AppText.caption),
          ),
      ],
    );
  }
}

class _MonthCalendar extends StatelessWidget {
  final Map<DateTime, WorkDay?> records;
  final DateTime selected;
  final DateTime now;
  final ValueChanged<DateTime> onSelect;
  const _MonthCalendar({
    required this.records,
    required this.selected,
    required this.now,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final days = records.keys.toList();
    final cells = <DateTime?>[...List.filled(days.first.weekday % 7, null), ...days];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    return AppPanel(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              for (final name in const ['일', '월', '화', '수', '목', '금', '토'])
                Expanded(
                  child: Text(name, textAlign: TextAlign.center, style: AppText.caption),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var row = 0; row < cells.length; row += 7)
            Row(
              children: [
                for (final day in cells.sublist(row, row + 7))
                  Expanded(
                    child: day == null
                        ? const SizedBox.shrink()
                        : Padding(padding: const EdgeInsets.all(1), child: _day(day)),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _day(DateTime day) {
    final record = records[day];
    final isSelected = sameDay(day, selected);
    final tag = record?.mark?.label ?? (sameDay(day, now) ? '오늘' : '');
    final color = switch (record?.mark) {
      DayMark.late => AppColors.wait,
      DayMark.leave => AppColors.select,
      DayMark.holiday => AppColors.absent,
      null => record == null ? Colors.transparent : AppColors.work,
    };
    return AppPressable(
      onPressed: () => onSelect(day),
      selected: isSelected,
      strong: isSelected,
      shadow: isSelected,
      quietLine: Colors.transparent,
      color: isSelected && record == null ? AppColors.panel : color,
      semanticLabel:
          '${day.month}월 ${day.day}일 ${weekdayOf(day)}요일 $tag ${record?.start == null ? '기록 없음' : '근무'}',
      padding: EdgeInsets.zero,
      alignment: null,
      child: SizedBox(
        height: 43,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${day.day}', style: AppText.mono(14)),
            if (tag.isNotEmpty)
              Text(tag, style: AppText.label.copyWith(fontSize: 11, height: 1.2)),
          ],
        ),
      ),
    );
  }
}
