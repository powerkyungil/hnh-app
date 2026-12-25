import 'attendance.dart';

enum RequestKind {
  leave('leave', '연차', '휴가'),
  halfAm('half_am', '오전 반차', '오전반차'),
  halfPm('half_pm', '오후 반차', '오후반차'),
  field('field', '외근', '외근'),
  correction('correction', '기록 정정', '정정');

  const RequestKind(this.code, this.label, this.tag);
  final String code;
  final String label;

  /// 달력처럼 좁은 곳에 쓰는 이름
  final String tag;

  /// 여러 날을 한 번에 신청할 수 있는지
  bool get isRange => this == leave || this == field;

  static RequestKind parse(Object? code) => values.firstWhere((k) => k.code == code);
}

enum RequestStatus {
  pending('대기 중'),
  approved('승인'),
  rejected('거절');

  const RequestStatus(this.label);
  final String label;
}

class WorkRequest {
  final int id;

  /// 사장 화면에서만 있다.
  final String? employee;
  final RequestKind kind;
  final RequestStatus status;
  final String startDate;
  final String endDate;
  final String reason;

  /// 정정할 시각과 정정 전 시각. 한국 시각이다.
  final DateTime? checkIn;
  final DateTime? checkOut;
  final DateTime? oldCheckIn;
  final DateTime? oldCheckOut;

  WorkRequest.fromJson(Map<String, dynamic> json)
      : id = json['id'] as int,
        employee = json['name'] as String?,
        kind = RequestKind.parse(json['kind']),
        status = RequestStatus.values.byName(json['status'] as String),
        startDate = json['startDate'] as String,
        endDate = json['endDate'] as String,
        reason = json['reason'] as String,
        checkIn = _time(json['checkIn']),
        checkOut = _time(json['checkOut']),
        oldCheckIn = _time(json['oldCheckIn']),
        oldCheckOut = _time(json['oldCheckOut']);

  static DateTime? _time(Object? value) => value == null ? null : toKorea(DateTime.parse(value as String));

  String get period => startDate == endDate ? startDate : '$startDate ~ $endDate';
}

/// 한 달의 근무 기록과 승인된 휴가, 외근. 키는 'YYYY-MM-DD'이다.
class MonthRecord {
  final Map<String, WorkDay> days;
  final Map<String, List<RequestKind>> plans;
  const MonthRecord({this.days = const {}, this.plans = const {}});

  factory MonthRecord.fromJson(Map<String, dynamic> json) {
    final days = (json['days'] as List).cast<Map<String, dynamic>>().map(WorkDay.fromJson);
    final plans = <String, List<RequestKind>>{};
    for (final plan in (json['plans'] as List).cast<Map<String, dynamic>>()) {
      final end = DateTime.parse('${plan['endDate']}T00:00:00Z');
      for (var d = DateTime.parse('${plan['startDate']}T00:00:00Z');
          !d.isAfter(end);
          d = d.add(const Duration(days: 1))) {
        (plans[dateKey(d)] ??= []).add(RequestKind.parse(plan['kind']));
      }
    }
    return MonthRecord(days: {for (final day in days) day.date: day}, plans: plans);
  }
}
