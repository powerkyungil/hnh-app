enum EmployeeStatus {
  work('근무'),
  field('외근'),
  leave('휴가'),
  absent('미출근');

  const EmployeeStatus(this.label);
  final String label;
}

class Employee {
  final String id;
  final String name;
  final String team;
  final String rank;
  final String joinDate;
  final String phone;
  final String email;
  final EmployeeStatus status;
  final String? startTime;

  const Employee({
    required this.id,
    required this.name,
    required this.team,
    required this.rank,
    required this.joinDate,
    required this.phone,
    required this.email,
    this.status = EmployeeStatus.work,
    this.startTime,
  });
}

/// 기존 화면에 있던 예시 직원 10명. 출근 상태와 시각은 기존 히스토리 화면의
/// 예시(전원 정상출근, 08:50)를 따른다. 서버를 연결할 때 이 함수를 바꾼다.
List<Employee> loadEmployees() => List.generate(
      10,
      (index) => Employee(
        id: 'emp_${index + 1}',
        name: '직원 ${index + 1}',
        team: index % 3 == 0 ? '기획팀' : (index % 2 == 0 ? '디자인팀' : '개발팀'),
        rank: index == 0 ? '팀장' : '사원',
        joinDate: '2023.01.${(index + 1).toString().padLeft(2, '0')}',
        phone: '010-1234-567$index',
        email: 'emp${index + 1}@hnhtech.com',
        startTime: '08:50',
      ),
    );
