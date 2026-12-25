import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/api.dart';
import '../../data/attendance.dart';
import '../../data/work_request.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/app_parts.dart';
import '../../widgets/date_bar.dart';

/// 신청 화면을 연다. 신청했으면 알림을 띄우고 true를 돌려준다.
Future<bool> openRequestForm(
  BuildContext context, {
  RequestKind kind = RequestKind.leave,
  DateTime? date,
  WorkDay? record,
}) async {
  final sent = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (context) => RequestCreateScreen(kind: kind, date: date ?? koreaNow(), record: record),
    ),
  );
  if (sent != true) return false;
  if (context.mounted) showAppMessage(context, '신청했어요. 사장님이 승인하면 반영돼요.');
  return true;
}

class RequestCreateScreen extends StatefulWidget {
  final RequestKind kind;
  final DateTime date;

  /// 정정할 날의 지금 기록. 시각을 미리 채운다.
  final WorkDay? record;
  const RequestCreateScreen({super.key, required this.kind, required this.date, this.record});

  @override
  State<RequestCreateScreen> createState() => _RequestCreateScreenState();
}

class _RequestCreateScreenState extends State<RequestCreateScreen> {
  final _reasonController = TextEditingController();
  late RequestKind _kind = widget.kind;
  late DateTime _start = widget.date;
  late DateTime _end = widget.date;
  late TimeOfDay? _checkIn = _timeOf(widget.record?.start);
  late TimeOfDay? _checkOut = _timeOf(widget.record?.end);
  bool _isBusy = false;

  static TimeOfDay? _timeOf(DateTime? t) => t == null ? null : TimeOfDay(hour: t.hour, minute: t.minute);
  static String? _timeText(TimeOfDay? t) => t == null ? null : '${two(t.hour)}:${two(t.minute)}';

  bool get _isToday => sameDay(_start, koreaNow());

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _setStart(DateTime date) => setState(() {
        if (!sameDay(date, _start)) _checkIn = _checkOut = null;
        _start = date;
        if (!_kind.isRange || dateKey(_end).compareTo(dateKey(date)) < 0) _end = date;
      });

  Future<void> _pickTime({required bool checkIn}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (checkIn ? _checkIn : _checkOut) ?? TimeOfDay(hour: checkIn ? 9 : 18, minute: 0),
      helpText: checkIn ? '출근 시각' : '퇴근 시각',
      cancelText: '취소',
      confirmText: '확인',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => checkIn ? _checkIn = picked : _checkOut = picked);
  }

  Future<void> _submit() async {
    if (_kind == RequestKind.correction && (_checkIn == null || (_checkOut == null && !_isToday))) {
      showAppMessage(context, '출근과 퇴근 시각을 모두 골라주세요.');
      return;
    }
    if (_kind.isRange && dateKey(_end).compareTo(dateKey(_start)) < 0) {
      showAppMessage(context, '종료일이 시작일보다 빨라요.');
      return;
    }
    setState(() => _isBusy = true);
    try {
      await ApiScope.of(context).createRequest({
        'kind': _kind.code,
        if (_kind.isRange) ...{
          'startDate': dateKey(_start),
          'endDate': dateKey(_end),
        } else
          'date': dateKey(_start),
        if (_kind == RequestKind.correction) ...{
          'checkIn': ?_timeText(_checkIn),
          'checkOut': ?_timeText(_checkOut),
        },
        'reason': _reasonController.text.trim(),
      });
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      showAppMessage(context, errorText(error));
    }
  }

  @override
  Widget build(BuildContext context) => FormScaffold(
        title: '새 신청',
        body: ListView(
          padding: const EdgeInsets.fromLTRB(AppSizes.page, 12, AppSizes.page, 24),
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final kind in RequestKind.values)
                  AppPressable(
                    onPressed: () => setState(() {
                      _kind = kind;
                      if (!kind.isRange) _end = _start;
                    }),
                    selected: kind == _kind,
                    strong: kind == _kind,
                    shadow: kind == _kind,
                    color: kind == _kind ? AppColors.select : AppColors.panel,
                    child: Text(kind.label, style: AppText.button),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            Text(_kind.isRange ? '시작일' : '날짜', style: AppText.label),
            const SizedBox(height: 6),
            DateBar(date: _start, onChanged: _setStart),
            if (_kind.isRange) ...[
              const SizedBox(height: 16),
              Text('종료일', style: AppText.label),
              const SizedBox(height: 6),
              DateBar(date: _end, onChanged: (date) => setState(() => _end = date)),
            ],
            if (_kind == RequestKind.correction) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _timeField('출근', _checkIn, checkIn: true)),
                  const SizedBox(width: 12),
                  Expanded(child: _timeField('퇴근', _checkOut, checkIn: false)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _isToday && _checkOut == null
                    ? '아직 근무 중이면 퇴근 시각은 비워두세요.'
                    : '퇴근이 출근보다 이르면 다음 날 퇴근으로 저장돼요.',
                style: AppText.caption,
              ),
            ],
            const SizedBox(height: 16),
            AppField(
              label: '사유 (선택)',
              hint: '사장님께 전할 내용을 입력하세요',
              controller: _reasonController,
              inputFormatters: [LengthLimitingTextInputFormatter(200)],
            ),
            const SizedBox(height: 24),
            AppButton.primary(_isBusy ? '신청 중…' : '신청하기', onPressed: _isBusy ? null : _submit),
          ],
        ),
      );

  Widget _timeField(String label, TimeOfDay? time, {required bool checkIn}) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(child: Text(label, style: AppText.label)),
          const SizedBox(height: 6),
          AppPressable(
            onPressed: () => _pickTime(checkIn: checkIn),
            shadow: false,
            semanticLabel: '$label 시각 ${_timeText(time) ?? '선택 안 함'}',
            child: Text(_timeText(time) ?? '--:--', style: AppText.mono(17)),
          ),
        ],
      );
}
