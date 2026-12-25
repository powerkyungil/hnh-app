import 'package:flutter/material.dart';
import '../../data/api.dart';
import '../../data/attendance.dart';
import '../../data/location.dart';
import '../../data/notice.dart';
import '../../data/work_request.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/app_parts.dart';
import '../../widgets/clock_widget.dart';
import '../../widgets/iso/office_scene.dart';
import '../../widgets/iso/person.dart';
import 'check_in_sheet.dart';

typedef _HomeData = ({
  WorkDay? today,
  Workplace? workplace,
  Map<String, WorkDay> days,
  Map<String, List<RequestKind>> plans,
  List<Notice>? notices,
});

class EmployeeHomeView extends StatefulWidget {
  const EmployeeHomeView({super.key});

  @override
  State<EmployeeHomeView> createState() => _EmployeeHomeViewState();
}

class _EmployeeHomeViewState extends State<EmployeeHomeView> {
  int? _expandedNoticeId;
  bool _isBusy = false;

  Future<_HomeData> _load(Api api) async {
    final now = koreaNow();
    final monday = DateTime.utc(now.year, now.month, now.day - now.weekday + 1);
    final months = [now, if (monday.month != now.month) monday];
    // 공지를 못 불러와도 출퇴근은 할 수 있어야 한다.
    final notices = api.notices(limit: 3).then<List<Notice>?>((page) => page.items, onError: (_) => null);
    final (todayRequest, monthRequests) = (api.today(), Future.wait(months.map(api.month)));
    await Future.wait<Object?>([todayRequest, monthRequests]);
    final (today, records) = (await todayRequest, await monthRequests);
    return (
      notices: await notices,
      today: today.day,
      workplace: today.workplace,
      days: {for (final month in records) ...month.days},
      plans: {for (final month in records) ...month.plans},
    );
  }

  Future<void> _record({required bool checkIn, CurrentLocation? location, required Future<void> Function() reload}) async {
    final api = ApiScope.of(context);
    setState(() => _isBusy = true);
    String message;
    try {
      checkIn ? await api.checkIn(location) : await api.checkOut();
      message = checkIn ? '출근 처리가 완료되었어요 🎉' : '퇴근 처리가 완료되었어요';
    } catch (error) {
      message = errorText(error);
    }
    // 응답을 못 받았어도 서버에는 저장됐을 수 있으므로 항상 다시 불러온다.
    await reload();
    if (!mounted) return;
    setState(() => _isBusy = false);
    showAppMessage(context, message);
  }

  Future<void> _checkInNear(Workplace workplace, Future<void> Function() reload) async {
    final location = await showCheckInSheet(context, workplace);
    if (location != null && mounted) await _record(checkIn: true, location: location, reload: reload);
  }

  void _showConfirmSheet({required bool checkIn, required Future<void> Function() reload}) {
    final action = checkIn ? '출근' : '퇴근';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.page),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('지금 $action할까요?', style: AppText.title.copyWith(fontSize: 22)),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      '취소',
                      large: true,
                      onPressed: () => Navigator.pop(sheetContext),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton.primary(
                      '$action하기',
                      color: checkIn ? AppColors.work : AppColors.select,
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _record(checkIn: checkIn, reload: reload);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AppLoader<_HomeData>(
    load: _load,
    builder: (context, data, reload) =>
        ClockWidget(builder: (context, now) => _content(data, now, reload)),
  );

  Widget _content(_HomeData data, DateTime now, Future<void> Function() reload) {
    final today = data.today;
    final status = switch (today) {
      null => WorkStatus.before,
      // 앱을 켜 둔 채 날이 바뀌면 새로 출근할 수 있다
      WorkDay(isWorking: false) when today.date != dateKey(now) => WorkStatus.before,
      _ => today.isWorking ? WorkStatus.working : WorkStatus.done,
    };
    final worked = today?.worked(now);
    final (badge, badgeColor) = switch (status) {
      WorkStatus.before => ('출근 전', AppColors.wait),
      WorkStatus.working => ('근무 중', AppColors.work),
      WorkStatus.done => ('퇴근 완료', AppColors.select),
    };
    final plans = data.plans[dateKey(now)] ?? const <RequestKind>[];
    final hint = switch (status) {
      WorkStatus.before when plans.isNotEmpty =>
        '오늘은 ${plans.map((plan) => plan.label).join(', ')} 일정이 있어요',
      WorkStatus.before => '출근하면 근무 시간이 기록돼요',
      WorkStatus.working => '${clockText(today!.start)}에 출근했어요. 지금까지 ${hoursSentence(worked!)} 근무',
      WorkStatus.done =>
        worked == null ? '퇴근 기록이 없어요' : '오늘도 수고하셨어요. ${hoursSentence(worked)} 근무했어요',
    };

    return AppRefresh(
      onRefresh: reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppSizes.page, 4, AppSizes.page, 28),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${now.month}월 ${now.day}일 ${weekdayOf(now)}요일', style: AppText.caption),
                    Text(clockText(now), style: AppText.mono(52).copyWith(height: 1.15)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppBadge(badge, color: badgeColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder(
            valueListenable: ApiScope.of(context).currentUser,
            builder: (_, user, _) => user == null
                ? const SizedBox.shrink()
                : OfficeScene(status: status, look: PersonLook.of(user.id, user.gender, now)),
          ),
          const SizedBox(height: 14),
          switch (status) {
            _ when _isBusy => const AppButton('처리 중…', large: true, onPressed: null),
            WorkStatus.before => AppButton.primary(
              '출근하기',
              onPressed: () => switch (data.workplace) {
                final workplace? => _checkInNear(workplace, reload),
                null => _showConfirmSheet(checkIn: true, reload: reload),
              },
            ),
            WorkStatus.working => AppButton.primary(
              '퇴근하기',
              color: AppColors.select,
              onPressed: () => _showConfirmSheet(checkIn: false, reload: reload),
            ),
            WorkStatus.done => const AppButton('오늘 근무 완료', large: true, onPressed: null),
          },
          const SizedBox(height: 14),
          Semantics(
            liveRegion: true,
            child: Text(hint, textAlign: TextAlign.center, style: AppText.caption),
          ),
          const SizedBox(height: 14),
          _WeekSummary(
            days: {...data.days, ?today?.date: ?today},
            today: status == WorkStatus.before ? null : today,
            now: now,
          ),
          const SizedBox(height: 28),
          Text('최근 공지사항', style: AppText.heading),
          const SizedBox(height: 10),
          if (data.notices == null)
            Text('공지사항을 불러오지 못했어요. 아래로 당겨 다시 시도해주세요.', style: AppText.caption)
          else if (data.notices!.isEmpty)
            Text('등록된 공지사항이 없습니다.', style: AppText.caption),
          for (final notice in data.notices ?? const <Notice>[])
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppExpandable(
                title: notice.title,
                subtitle: notice.date,
                monoSubtitle: true,
                expanded: _expandedNoticeId == notice.id,
                onToggle: () => setState(() {
                  _expandedNoticeId = _expandedNoticeId == notice.id ? null : notice.id;
                }),
                details: [Text(notice.content, style: AppText.body)],
              ),
            ),
        ],
      ),
    );
  }
}

/// 출근, 퇴근, 이번 주 시간과 요일별 막대
class _WeekSummary extends StatelessWidget {
  final Map<String, WorkDay> days;
  final WorkDay? today;
  final DateTime now;
  const _WeekSummary({required this.days, required this.today, required this.now});

  @override
  Widget build(BuildContext context) {
    final week = [
      for (var i = 1; i <= 7; i++) DateTime.utc(now.year, now.month, now.day - now.weekday + i),
    ];
    final hours = [for (final d in week) days[dateKey(d)]?.worked(now)];
    final total = hours.whereType<Duration>().fold(Duration.zero, (a, b) => a + b);

    return Column(
      children: [
        AppPanel(
          padding: EdgeInsets.zero,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _stat('출근', clockText(today?.start)),
                const VerticalDivider(width: 1, color: AppColors.line),
                _stat('퇴근', clockText(today?.end)),
                const VerticalDivider(width: 1, color: AppColors.line),
                _stat('이번 주', hoursText(total)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 7; i++)
              // 주말은 기록이 있을 때만 보여준다
              if (i < 5 || hours[i] != null) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: _bar(week[i], hours[i])),
              ],
          ],
        ),
      ],
    );
  }

  Widget _stat(String title, String value) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.caption.copyWith(fontSize: 13)),
          const SizedBox(height: 2),
          Text(value, style: AppText.mono(19)),
        ],
      ),
    ),
  );

  Widget _bar(DateTime day, Duration? worked) {
    final isToday = sameDay(day, now);
    final name = isToday ? '오늘' : weekdayOf(day);
    return Semantics(
      label: '$name ${worked == null ? '기록 없음' : hoursSentence(worked)}',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(worked == null ? '' : hoursText(worked), style: AppText.mono(13)),
          const SizedBox(height: 4),
          Container(
            height: worked == null ? 8 : (worked.inMinutes / 8).clamp(8, 76).toDouble(),
            decoration: BoxDecoration(
              color: worked == null
                  ? AppColors.panel
                  : (isToday ? AppColors.select : AppColors.work),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.line),
            ),
          ),
          const SizedBox(height: 4),
          Text(name, style: AppText.caption.copyWith(fontSize: 13)),
        ],
      ),
    );
  }
}
