import 'attendance.dart';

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
  final WorkDay? day;

  Employee.fromJson(Map<String, dynamic> json)
      : id = json['id'] as int,
        name = json['name'] as String,
        day = json['attendance'] == null
            ? null
            : WorkDay.fromJson(json['attendance'] as Map<String, dynamic>);

  /// 외근과 휴가는 신청 기능이 생기면 서버가 알려준다.
  EmployeeStatus get status => switch (day) {
        null => EmployeeStatus.absent,
        final day => day.isWorking ? EmployeeStatus.work : EmployeeStatus.done,
      };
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
