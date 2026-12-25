import 'package:flutter/material.dart';
import '../../data/api.dart';
import '../../data/attendance.dart';
import '../../data/work_request.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/app_parts.dart';
import '../../widgets/date_bar.dart';
import 'request_create_screen.dart';

class EmployeeHistoryView extends StatefulWidget {
  const EmployeeHistoryView({super.key});

  @override
  State<EmployeeHistoryView> createState() => _EmployeeHistoryViewState();
}

class _EmployeeHistoryViewState extends State<EmployeeHistoryView> {
  DateTime _selectedDate = koreaNow();

  /// 'YYYY-MM'을 키로 하는, 이미 불러온 달
  final Map<String, MonthRecord> _months = {};
  String? _problem;

  String get _monthKey => dateKey(_selectedDate).substring(0, 7);

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _select(DateTime date) {
    final previous = _monthKey;
    setState(() => _selectedDate = date);
    if (_monthKey != previous || _problem != null) _load();
  }

  Future<void> _load() async {
    final key = _monthKey;
    if (_problem != null) setState(() => _problem = null);
    try {
      final record = await ApiScope.of(context).month(_selectedDate);
      if (mounted) setState(() => _months[key] = record);
    } catch (error) {
      if (mounted && key == _monthKey) setState(() => _problem = errorText(error));
    }
  }

  void _moveMonth(int delta) {
    final first = DateTime.utc(_selectedDate.year, _selectedDate.month + delta);
    final lastDay = DateTime.utc(first.year, first.month + 1, 0).day;
    _select(DateTime.utc(first.year, first.month, _selectedDate.day.clamp(1, lastDay)));
  }

  @override
  Widget build(BuildContext context) {
    final now = koreaNow();
    final month = _selectedDate.month;
    final loaded = _months[_monthKey];
    final records = loaded?.days ?? const <String, WorkDay>{};
    final plans = loaded?.plans ?? const <String, List<RequestKind>>{};
    final selectedPlans = plans[dateKey(_selectedDate)] ?? const <RequestKind>[];
    final selected = records[dateKey(_selectedDate)];

    // 고른 날짜까지의 최근 근무 4일
    final recent = records.values
        .where((d) => d.date.compareTo(dateKey(_selectedDate)) <= 0)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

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
            AppBadge('근무 ${records.length}일', color: AppColors.work),
            AppBadge('지각 ${records.values.where((d) => d.late).length}회', color: AppColors.wait),
            if (records.values.any((d) => d.missingCheckout))
              AppBadge(
                '퇴근 누락 ${records.values.where((d) => d.missingCheckout).length}회',
                color: AppColors.absent,
              ),
          ],
        ),
        const SizedBox(height: 14),
        _MonthCalendar(records: records, plans: plans, selected: _selectedDate, now: now, onSelect: _select),
        if (_problem != null)
          AppRetry(message: _problem!, onRetry: _load)
        else if (loaded == null)
          const AppLoading(),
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
                    if (selectedPlans.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final plan in selectedPlans) AppBadge(plan.label, color: _planColor(plan)),
                        ],
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      selected == null
                          ? (loaded == null ? '불러오지 않았어요' : '기록이 없어요')
                          : '${clockText(selected.start)} - ${clockText(selected.end)}'
                              '${selected.mark == null ? '' : ' (${selected.mark!.label})'}',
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
        if (loaded != null && dateKey(_selectedDate).compareTo(dateKey(now)) <= 0) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: AppButton(
              '기록 정정 신청',
              onPressed: () => openRequestForm(
                context,
                kind: RequestKind.correction,
                date: _selectedDate,
                record: selected,
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        Text('최근 근무', style: AppText.heading),
        for (final record in recent.take(4))
          Container(
            constraints: const BoxConstraints(minHeight: 52),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                Expanded(child: Text(_dayName(record.date), style: AppText.body)),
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
        if (loaded != null && recent.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text('기록이 없어요', style: AppText.caption),
          ),
      ],
    );
  }

  String _dayName(String date) {
    final d = DateTime.parse(date);
    return '${d.day}일 ${weekdayOf(d)}';
  }
}

Color _planColor(RequestKind plan) => plan == RequestKind.field ? AppColors.select : AppColors.wait;

class _MonthCalendar extends StatelessWidget {
  final Map<String, WorkDay> records;
  final Map<String, List<RequestKind>> plans;
  final DateTime selected;
  final DateTime now;
  final ValueChanged<DateTime> onSelect;
  const _MonthCalendar({
    required this.records,
    required this.plans,
    required this.selected,
    required this.now,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final count = DateTime.utc(selected.year, selected.month + 1, 0).day;
    final days = [for (var d = 1; d <= count; d++) DateTime.utc(selected.year, selected.month, d)];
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
    final record = records[dateKey(day)];
    final isSelected = sameDay(day, selected);
    final plan = plans[dateKey(day)]?.first;
    final planTag = switch (plan) {
      RequestKind.halfAm || RequestKind.halfPm => '반차',
      _ => plan?.tag,
    };
    final tag = record?.mark?.label ?? planTag ?? (sameDay(day, now) ? '오늘' : '');
    final color = switch (record?.mark) {
      DayMark.late => AppColors.wait,
      DayMark.missing => AppColors.absent,
      null when plan != null => _planColor(plan),
      null => record == null ? Colors.transparent : AppColors.work,
    };
    return AppPressable(
      onPressed: () => onSelect(day),
      selected: isSelected,
      strong: isSelected,
      shadow: isSelected,
      quietLine: Colors.transparent,
      color: isSelected && record == null && plan == null ? AppColors.panel : color,
      semanticLabel:
          '${day.month}월 ${day.day}일 ${weekdayOf(day)}요일 $tag ${record == null ? '기록 없음' : '근무'}',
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
