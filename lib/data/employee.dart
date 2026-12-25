import 'attendance.dart';
import 'gender.dart';
import 'work_request.dart';

enum EmployeeStatus {
  work('근무'),
  done('퇴근'),
  field('외근'),
  leave('휴가'),
  absent('미출근');

  const EmployeeStatus(this.label);
  final String label;
}

/// 하루 현황에 나오는 직원
class Employee {
  final int id;
  final String name;
  final Gender? gender;
  final WorkDay? day;

  /// 그날 승인된 휴가와 외근
  final List<RequestKind> plans;

  Employee.fromJson(Map<String, dynamic> json)
      : id = json['id'] as int,
        name = json['name'] as String,
        gender = Gender.parse(json['gender']),
        day = json['attendance'] == null
            ? null
            : WorkDay.fromJson(json['attendance'] as Map<String, dynamic>),
        plans = (json['plans'] as List).map(RequestKind.parse).toList();

  /// 출퇴근 기록이 있으면 기록을 따르고, 없으면 승인된 신청을 따른다.
  /// 오후 반차는 오전에 출근해야 하므로 기록이 없으면 미출근이다.
  EmployeeStatus get status {
    final day = this.day;
    if (day != null && !day.isWorking) return EmployeeStatus.done;
    if (plans.contains(RequestKind.field)) return EmployeeStatus.field;
    if (day != null) return EmployeeStatus.work;
    if (plans.contains(RequestKind.leave) || plans.contains(RequestKind.halfAm)) return EmployeeStatus.leave;
    return EmployeeStatus.absent;
  }

  /// 반차와 지각처럼 상태만으로는 알 수 없는 내용
  String get memo => [
        ?day?.mark?.label,
        for (final plan in plans)
          if (plan.tag != status.label) plan.tag,
      ].join(', ');
}

/// 직원 관리에 나오는 정보
class EmployeeInfo {
  final int id;
  final String name;
  final String phone;
  final String? email;
  final String joinedOn;

  EmployeeInfo.fromJson(Map<String, dynamic> json)
      : id = json['id'] as int,
        name = json['name'] as String,
        phone = json['phone'] as String,
        email = json['email'] as String?,
        joinedOn = json['joinedOn'] as String;
}
