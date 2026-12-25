/// 직원 홈 화면의 상태
enum WorkStatus { before, working, done }

/// 달력에 표시하는 특별한 날
enum DayMark {
  late('지각'),
  missing('누락');

  const DayMark(this.label);
  final String label;
}

/// 서버에 저장된 하루 근무. 시각은 모두 한국 시각이다.
class WorkDay {
  /// 'YYYY-MM-DD'
  final String date;
  final DateTime start;
  final DateTime? end;
  final bool late;

  /// 퇴근을 누르지 않은 채 지나간 날
  final bool missingCheckout;
  final int breakMinutes;

  WorkDay.fromJson(Map<String, dynamic> json)
      : date = json['date'] as String,
        start = toKorea(DateTime.parse(json['checkIn'] as String)),
        end = json['checkOut'] == null ? null : toKorea(DateTime.parse(json['checkOut'] as String)),
        late = json['late'] as bool,
        missingCheckout = json['status'] == 'missing_checkout',
        breakMinutes = json['breakMinutes'] as int;

  bool get isWorking => end == null && !missingCheckout;

  DayMark? get mark => missingCheckout ? DayMark.missing : (late ? DayMark.late : null);

  /// 서버의 workedMinutes와 같은 계산이다. 근무 중에 화면의 시간을 매분 늘리려고 앱에서도 계산한다.
  /// 퇴근이 누락된 날은 알 수 없어 null이다.
  Duration? worked(DateTime now) {
    if (missingCheckout) return null;
    final total = (end ?? now).difference(start).inMinutes.clamp(0, 1 << 31);
    final rest = (total - 240).clamp(0, breakMinutes);
    return Duration(minutes: total - rest);
  }
}

const weekdayNames = ['월', '화', '수', '목', '금', '토', '일'];

/// 휴대폰의 시간대와 상관없이 한국 시각을 쓴다.
DateTime toKorea(DateTime t) => t.toUtc().add(const Duration(hours: 9));

DateTime koreaNow() => toKorea(DateTime.now());

String weekdayOf(DateTime d) => weekdayNames[d.weekday - 1];

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

String two(int v) => v.toString().padLeft(2, '0');

String dateKey(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

String clockText(DateTime? t) => t == null ? '--:--' : '${two(t.hour)}:${two(t.minute)}';

String hoursText(Duration? d) => d == null ? '-:--' : '${d.inHours}:${two(d.inMinutes % 60)}';

String hoursSentence(Duration d) =>
    d.inHours == 0 ? '${d.inMinutes}분' : '${d.inHours}시간 ${d.inMinutes % 60}분';
