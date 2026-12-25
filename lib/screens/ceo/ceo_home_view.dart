import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/api.dart';
import '../../data/attendance.dart';
import '../../data/employee.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/app_parts.dart';
import '../../widgets/clock_widget.dart';
import '../../widgets/iso/seat_map.dart';

typedef _HomeData = ({List<Employee> employees, int pending});

class CeoHomeView extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const CeoHomeView({super.key, required this.onNavigate});

  @override
  State<CeoHomeView> createState() => _CeoHomeViewState();
}

class _CeoHomeViewState extends State<CeoHomeView> {
  /// null이면 전체
  EmployeeStatus? _filter;

  Future<void> _showInvite() async {
    final String code;
    try {
      code = await ApiScope.of(context).companyCode();
    } catch (error) {
      if (mounted) showAppMessage(context, errorText(error));
      return;
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('직원 초대', style: AppText.heading.copyWith(fontSize: 20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('아래 회사 코드를 직원에게 공유하여\n회원가입 시 입력하도록 안내해주세요.', style: AppText.body),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(AppSizes.controlRadius),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Expanded(child: SelectableText(code, style: AppText.mono(17))),
                  AppIconButton(
                    AppIcons.copy,
                    label: '회사 코드 복사',
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: code));
                      showAppMessage(context, '회사 코드가 복사되었습니다.');
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [AppButton('확인', color: AppColors.work, onPressed: () => Navigator.pop(ctx))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      AppLoader<_HomeData>(load: _load, builder: _content);

  Future<_HomeData> _load(Api api) async {
    // 신청 건수를 못 불러와도 현황은 보여준다.
    final pending = api.pendingRequestCount().then((count) => count, onError: (_) => 0);
    return (employees: await api.employeesOn(koreaNow()), pending: await pending);
  }

  Widget _content(BuildContext context, _HomeData data, Future<void> Function() reload) {
    final employees = data.employees;
    int count(EmployeeStatus status) => employees.where((e) => e.status == status).length;
    final working = count(EmployeeStatus.work) + count(EmployeeStatus.field);
    final rows = employees.where((e) => _filter == null || e.status == _filter).toList();

    final seats = AppPanel(
      padding: const EdgeInsets.all(12),
      child: SeatMap(employees: employees, filter: _filter),
    );
    final table = AppTable(
      minWidth: 350,
      columns: const ['이름', '출근', '상태', '메모'],
      flex: const [27, 22, 30, 21],
      emptyText: employees.isEmpty ? '아직 가입한 직원이 없어요. 아래에서 초대해보세요.' : '해당하는 직원이 없어요',
      rows: [
        for (final e in rows)
          [
            Text(e.name, style: AppText.strong),
            Text(clockText(e.day?.start), style: AppText.mono(15)),
            AppBadge(e.status.label, color: shadeOf(e.status).top),
            Text(e.memo, style: AppText.caption),
          ],
      ],
    );

    return LayoutBuilder(
      builder: (context, box) {
        final sideBySide = box.maxWidth >= 1000;
        return AppRefresh(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              sideBySide ? 28 : AppSizes.page,
              sideBySide ? 26 : 8,
              sideBySide ? 28 : AppSizes.page,
              32,
            ),
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 16,
                runSpacing: 4,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('사장님, 오늘도 화이팅하세요!', style: AppText.caption),
                      Semantics(
                        header: true,
                        child: Text(
                          '오늘 ${employees.length}명 중 $working명이 일하고 있어요',
                          style: AppText.title.copyWith(fontSize: sideBySide ? 30 : 24),
                        ),
                      ),
                    ],
                  ),
                  ClockWidget(
                    builder: (context, now) => Text(
                      '${now.month}.${now.day} ${weekdayOf(now)} ${clockText(now)}',
                      style: AppText.mono(16),
                    ),
                  ),
                ],
              ),
              if (data.pending > 0) ...[
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: AppButton(
                    '확인할 신청 ${data.pending}건',
                    color: AppColors.wait,
                    onPressed: () => widget.onNavigate(3),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _filterChip(null, '전체', employees.length, AppColors.panel),
                  for (final s in EmployeeStatus.values)
                    _filterChip(s, s.label, count(s), shadeOf(s).top),
                ],
              ),
              const SizedBox(height: 20),
              if (sideBySide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 23, child: seats),
                    const SizedBox(width: 20),
                    Expanded(flex: 20, child: table),
                  ],
                )
              else ...[
                seats,
                const SizedBox(height: 16),
                table,
              ],
              const SizedBox(height: 24),
              Text('바로가기', style: AppText.heading),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  AppButton(
                    '직원 초대하기',
                    icon: AppIcons.plus,
                    color: AppColors.work,
                    onPressed: _showInvite,
                  ),
                  AppButton('새로고침', onPressed: reload),
                  AppButton('직원 기록', onPressed: () => widget.onNavigate(1)),
                  AppButton('직원 전체보기', onPressed: () => widget.onNavigate(2)),
                  AppButton('직원 신청', onPressed: () => widget.onNavigate(3)),
                  AppButton('공지사항', onPressed: () => widget.onNavigate(4)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _filterChip(EmployeeStatus? status, String label, int count, Color color) {
    final selected = status == _filter;
    return AppPressable(
      onPressed: () => setState(() => _filter = status),
      selected: selected,
      strong: selected,
      shadow: selected,
      color: color,
      semanticLabel: '$label $count명',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: AppText.button),
          const SizedBox(width: 8),
          Text('$count', style: AppText.mono(16)),
        ],
      ),
    );
  }
}
