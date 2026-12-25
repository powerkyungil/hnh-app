/// 오늘의 근무 상태
enum WorkStatus { before, working, done }

/// 달력에 표시하는 특별한 날
enum DayMark {
  late('지각'),
  leave('연차'),
  holiday('휴일');

  const DayMark(this.label);
  final String label;
}

class WorkDay {
  final DateTime? start;
  final DateTime? end;
  final Duration rest;
  final DayMark? mark;
  const WorkDay({this.start, this.end, this.rest = Duration.zero, this.mark});

  Duration worked(DateTime now) =>
      start == null ? Duration.zero : (end ?? now).difference(start!) - rest;
}

/// 직원 한 명의 출퇴근 기록.
///
/// 오늘 기록은 버튼을 누른 실제 시각이며 앱을 켜 둔 동안만 남는다.
/// 지난 평일은 서버가 없어서 기존 화면에 있던 예시(08:50 - 18:00, 8시간 10분)를 쓴다.
/// 서버를 연결할 때는 [dayOf]만 바꾸면 모든 화면에 반영된다.
class Attendance {
  DateTime? _start;
  DateTime? _end;

  void checkIn(DateTime now) {
    _start = now;
    _end = null;
  }

  void checkOut(DateTime now) => _end = now;

  WorkStatus status(DateTime now) {
    if (_start == null) return WorkStatus.before;
    if (_end == null) return WorkStatus.working;
    return sameDay(_start!, now) ? WorkStatus.done : WorkStatus.before;
  }

  /// 진행 중이거나 오늘 끝난 근무
  WorkDay? current(DateTime now) =>
      status(now) == WorkStatus.before ? null : WorkDay(start: _start, end: _end);

  WorkDay? dayOf(DateTime date, DateTime now) {
    if (_start != null && sameDay(_start!, date)) return WorkDay(start: _start, end: _end);
    final day = DateTime(date.year, date.month, date.day);
    final today = DateTime(now.year, now.month, now.day);
    if (!day.isBefore(today) || day.weekday > DateTime.friday) return null;
    return WorkDay(
      start: DateTime(day.year, day.month, day.day, 8, 50),
      end: DateTime(day.year, day.month, day.day, 18),
      rest: const Duration(hours: 1),
    );
  }
}

const weekdayNames = ['월', '화', '수', '목', '금', '토', '일'];

String weekdayOf(DateTime d) => weekdayNames[d.weekday - 1];

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

String two(int v) => v.toString().padLeft(2, '0');

String clockText(DateTime? t) => t == null ? '--:--' : '${two(t.hour)}:${two(t.minute)}';

String hoursText(Duration d) => '${d.inHours}:${two(d.inMinutes % 60)}';

String hoursSentence(Duration d) =>
    d.inHours == 0 ? '${d.inMinutes}분' : '${d.inHours}시간 ${d.inMinutes % 60}분';
