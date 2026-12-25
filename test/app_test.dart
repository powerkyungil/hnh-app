import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hnh_app/data/api.dart';
import 'package:hnh_app/data/attendance.dart';
import 'package:hnh_app/data/employee.dart';
import 'package:hnh_app/data/gender.dart';
import 'package:hnh_app/data/location.dart';
import 'package:hnh_app/data/token_store.dart';
import 'package:hnh_app/main.dart';
import 'package:hnh_app/widgets/iso/office_scene.dart';
import 'package:hnh_app/widgets/iso/person.dart';
import 'package:hnh_app/widgets/iso/seat_map.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class MemoryStore implements TokenStore {
  String? token;
  MemoryStore([this.token]);

  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String value) async => token = value;
  @override
  Future<void> clear() async => token = null;
}

/// hnh-api와 같은 모양으로 답하는 가짜 서버
class FakeServer {
  final String role;
  String? gender;
  final requests = <String>[];
  final bodies = <String, Map<String, dynamic>>{};
  Map<String, dynamic>? today;
  bool offline = false;
  bool expired = false;
  List<Map<String, dynamic>> staff = [
    for (var i = 1; i <= 10; i++) {'id': i, 'name': '직원 $i'},
  ];

  List<Map<String, dynamic>> notices = [
    for (var i = 45; i >= 1; i--) {'id': i, 'title': '공지 $i', 'content': '$i번 내용', 'date': '2026-12-01'},
  ];
  bool noticesDown = false;
  bool temporary = false;
  Map<String, dynamic>? workplace;
  bool tooFar = false;
  List<String> staffPlans = [];
  List<Map<String, dynamic>> plans = [];
  List<Map<String, dynamic>> work = [];

  static Map<String, dynamic> request(int id, String kind, {String status = 'pending', String date = '2026-12-10'}) => {
        'id': id,
        'name': '직원 $id',
        'kind': kind,
        'status': status,
        'startDate': date,
        'endDate': date,
        'reason': '',
        'checkIn': kind == 'correction' ? '${date}T00:00:00.000Z' : null,
        'checkOut': kind == 'correction' ? '${date}T09:00:00.000Z' : null,
        'oldCheckIn': kind == 'correction' ? '${date}T00:40:00.000Z' : null,
        'oldCheckOut': null,
      };

  Map<String, dynamic> _requestPage(bool Function(Map<String, dynamic>) test) => {
        'requests': work.where(test).toList(),
        'hasMore': false,
        'pendingCount': work.where((r) => r['status'] == 'pending').length,
      };

  FakeServer(this.role);

  Map<String, dynamic> _addRequest(Map<String, dynamic> body) {
    work = [request(1, body['kind'] as String, date: (body['date'] ?? body['startDate']) as String), ...work];
    return {'id': 1};
  }

  Map<String, dynamic> _addNotice(Map<String, dynamic> body) {
    final notice = {'id': 46, 'date': '2026-12-02', ...body};
    notices = [notice, ...notices];
    return notice;
  }

  Map<String, dynamic> _noticePage(Map<String, String> query) {
    final before = int.tryParse(query['before'] ?? '');
    final rest = notices.where((n) => before == null || (n['id'] as int) < before).toList();
    final limit = int.parse(query['limit']!);
    return {'notices': rest.take(limit).toList(), 'hasMore': rest.length > limit};
  }

  static Map<String, dynamic> day(String date, String status, {bool late = false}) => {
        'date': date,
        'status': status,
        'checkIn': '${date}T00:00:00.000Z',
        'checkOut': status == 'done' ? '${date}T09:00:00.000Z' : null,
        'late': late,
        'breakMinutes': 60,
      };

  static Map<String, dynamic> _error(String code, String message) => {'code': code, 'message': message};

  Future<http.Response> handle(http.Request request) async {
    final path = request.url.path;
    final key = '${request.method} $path';
    requests.add(key);
    if (offline) throw http.ClientException('offline');
    if (request.body.isNotEmpty) bodies[key] = jsonDecode(request.body) as Map<String, dynamic>;
    final signedIn = request.headers['authorization'] == 'Bearer token-1' && !expired;

    final (int status, Object? body) = switch (key) {
      'POST /auth/login' when bodies[key]!['password'] != 'right-pass' =>
        (401, _error('LOGIN_FAILED', '아이디 또는 비밀번호가 맞지 않습니다.')),
      'POST /auth/login' => (200, {'token': 'token-1'}),
      'POST /auth/signup' => (201, {'token': 'token-1'}),
      _ when !signedIn => (401, _error('UNAUTHORIZED', '로그인이 필요합니다.')),
      'POST /auth/logout' => (204, null),
      'POST /me/password' when bodies[key]!['currentPassword'] != 'right-pass' =>
        (400, _error('WRONG_PASSWORD', '지금 비밀번호가 맞지 않습니다.')),
      'GET /me' || 'PATCH /me' || 'POST /me/password' => (
          200,
          {
            'id': 7,
            'role': role,
            'gender': bodies['PATCH /me']?['gender'] ?? gender,
            'name': '홍길동',
            'phone': bodies['PATCH /me']?['phone'] ?? '01012345678',
            'email': null,
            'joinedOn': '2026-12-01',
            'company': {'name': 'HNH Tech'},
            'mustChangePassword': temporary = temporary && key != 'POST /me/password',
          }
        ),
      'POST /company/employees/1/password-reset' => (200, {'loginId': 'hong1', 'temporaryPassword': 'abcde23456'}),
      'GET /attendance/today' => (200, {'attendance': today, 'workplace': workplace}),
      'POST /attendance/check-in' when tooFar =>
        (403, _error('TOO_FAR', '회사에서 약 320m 떨어져 있습니다. 100m 안에서 출근해주세요.')),
      'POST /attendance/check-in' => (201, today = day(dateKey(koreaNow()), 'working')),
      'POST /attendance/check-out' => (200, today = {...today!, 'status': 'done', 'checkOut': DateTime.now().toUtc().toIso8601String()}),
      'GET /attendance' => (
          200,
          {
            'days': [
              for (final d in [
                day('${request.url.queryParameters['month']}-01', 'done', late: true),
                day('${request.url.queryParameters['month']}-02', 'missing_checkout'),
              ])
                d,
            ],
            'plans': plans,
          }
        ),
      'GET /company' => (200, {'code': 'HNH-TESTCODE', 'workplace': workplace}),
      'PATCH /company' => (200, {'workplace': workplace = bodies[key]!['workplace'] as Map<String, dynamic>?}),
      'GET /company/employees' => (
          200,
          {
            'employees': [
              for (final e in staff) {...e, 'phone': '01011112222', 'email': 'a@b.co', 'joinedOn': '2026-12-01'},
            ],
          }
        ),
      'GET /company/attendance' => (
          200,
          {
            'employees': [
              for (final e in staff)
                {
                  ...e,
                  'plans': switch (e['id'] as int) {
                    1 => staffPlans,
                    3 => ['field'],
                    _ => <String>[],
                  },
                  'attendance': switch (e['id'] as int) {
                    1 => null,
                    2 => day('2026-12-01', 'done', late: true),
                    _ => day('2026-12-01', 'working'),
                  },
                },
            ],
          }
        ),
      'GET /requests' => (200, _requestPage((_) => true)),
      'POST /requests' => (201, _addRequest(bodies[key]!)),
      'DELETE /requests/1' => (204, work = work.where((r) => r['id'] != 1).toList()),
      'GET /company/requests' => (
          200,
          _requestPage((r) => (r['status'] == 'pending') == (request.url.queryParameters['pending'] == 'true')),
        ),
      'PATCH /company/requests/1' => (204, work.first['status'] = bodies[key]!['status']),
      'GET /notices' when noticesDown => (500, _error('INTERNAL', '잠시 후 다시 시도해주세요.')),
      'GET /notices' => (200, _noticePage(request.url.queryParameters)),
      'POST /notices' => (201, _addNotice(bodies[key]!)),
      'DELETE /notices/45' => (204, notices = notices.where((n) => n['id'] != 45).toList()),
      'DELETE /company/employees/1' => (204, staff = staff.skip(1).toList()),
      _ => (404, _error('NOT_FOUND', '없는 주소입니다.')),
    };
    return http.Response.bytes(status == 204 ? [] : utf8.encode(jsonEncode(body)), status);
  }
}

const phone = Size(390, 844);
const desktop = Size(1440, 900);

Future<Api> open(WidgetTester tester, FakeServer server, {
  Size size = phone,
  MemoryStore? store,
  Future<CurrentLocation> Function()? locate,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final api = Api(
    client: MockClient(server.handle),
    store: store ?? MemoryStore(),
    locate: locate ?? () => throw StateError('위치를 확인하면 안 된다'),
  );
  await tester.pumpWidget(MyApp(api: api));
  await tester.pumpAndSettle();
  return api;
}

Future<void> tapText(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// 화면 밖이라 아직 만들어지지 않은 항목까지 스크롤한다.
Future<void> scrollTo(WidgetTester tester, Finder finder, double delta) async {
  await tester.scrollUntilVisible(finder, delta, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
}

/// 알림이 버튼을 가리지 않도록 사라질 때까지 기다린다.
Future<void> waitForMessage(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

/// 사장 메뉴. 휴대폰에서는 짧은 이름을 쓴다.
Future<void> ceoMenu(WidgetTester tester, String label) async {
  const short = {'오늘 현황': '현황', '직원 기록': '기록', '직원 관리': '직원', '직원 신청': '신청', '공지사항': '공지'};
  final wide = tester.view.physicalSize.width >= 900;
  await tapText(tester, find.text(wide ? label : short[label]!).first);
}

Future<void> login(WidgetTester tester, {String password = 'right-pass'}) async {
  await tester.enterText(find.byType(TextField).at(0), 'hong');
  await tester.enterText(find.byType(TextField).at(1), password);
  await tapText(tester, find.text('시작하기'));
}

void main() {
  for (final size in [phone, desktop]) {
    final width = size.width.toInt();

    testWidgets('직원 화면이 넘치지 않는다 ($width)', (tester) async {
      await open(tester, FakeServer('employee'), size: size);
      await login(tester);
      expect(find.text('홍길동님'), findsOneWidget);
      expect(find.text('출근 전'), findsOneWidget);
      await tapText(tester, find.text('기록'));
      expect(find.text('${koreaNow().month}월 근무 기록'), findsOneWidget);
      expect(find.text('근무 2일'), findsOneWidget);
      expect(find.text('지각 1회'), findsOneWidget);
      expect(find.text('퇴근 누락 1회'), findsOneWidget);
      await tapText(tester, find.text('공지사항'));
      expect(find.text('공지 등록'), findsNothing);
      await tapText(tester, find.text('공지 45'));
      expect(find.text('45번 내용'), findsOneWidget);
    });

    testWidgets('관리자 화면이 넘치지 않는다 ($width)', (tester) async {
      await open(tester, FakeServer('ceo'), size: size);
      await login(tester);
      expect(find.text('HNH Tech'), findsOneWidget);
      expect(find.text('오늘 10명 중 8명이 일하고 있어요'), findsOneWidget);
      await ceoMenu(tester, '직원 기록');
      expect(find.text('정상출근'), findsNWidgets(8));
      expect(find.text('지각'), findsOneWidget);
      expect(find.text('기록 없음'), findsOneWidget);
      await ceoMenu(tester, '직원 관리');
      await tapText(tester, find.text('직원 1'));
      expect(find.text('a@b.co'), findsOneWidget);
      await ceoMenu(tester, '공지사항');
      await tapText(tester, find.text('공지 등록'));
      await tester.tap(find.text('등록 완료'));
      await tester.pump();
      expect(find.text('제목과 내용을 모두 입력해주세요.'), findsOneWidget);
    });
  }

  testWidgets('출근과 퇴근을 서버에 저장하고 화면을 바꾼다', (tester) async {
    final server = FakeServer('employee');
    await open(tester, server);
    await login(tester);
    await tapText(tester, find.text('출근하기'));
    await tapText(tester, find.text('출근하기').last);
    expect(server.requests, contains('POST /attendance/check-in'));
    await waitForMessage(tester);
    await scrollTo(tester, find.text('근무 중'), -100);
    expect(find.text('근무 중'), findsOneWidget);
    await tapText(tester, find.text('퇴근하기'));
    await tapText(tester, find.text('퇴근하기').last);
    expect(server.requests, contains('POST /attendance/check-out'));
    await scrollTo(tester, find.text('퇴근 완료'), -100);
    expect(find.text('퇴근 완료'), findsOneWidget);
    expect(find.text('오늘 근무 완료'), findsOneWidget);
  });

  testWidgets('회사 위치가 있으면 거리를 확인하고 범위 안에서만 출근한다', (tester) async {
    final server = FakeServer('employee')..workplace = {'latitude': 37.5, 'longitude': 127, 'radius': 100};
    var latitude = 37.503;
    var accuracy = 12.5;
    Object? problem = const ApiException('LOCATION', '위치 권한을 허용해야 해요.');
    await open(tester, server, locate: () async {
      if (problem != null) throw problem;
      return (latitude: latitude, longitude: 127.0, accuracy: accuracy);
    });
    await login(tester);
    await tapText(tester, find.text('출근하기'));
    expect(find.text('위치 권한을 허용해야 해요.'), findsOneWidget);
    expect(find.textContaining('저장하지 않아요.'), findsOneWidget);

    problem = null;
    await tapText(tester, find.text('다시 확인'));
    expect(find.text('회사에서 약 334m 떨어져 있어요. 100m 안에서 출근할 수 있어요.'), findsOneWidget);
    latitude = 37.5005;
    accuracy = 1500;
    await tapText(tester, find.text('다시 확인'));
    expect(find.textContaining('위치가 정확하지 않아요.'), findsOneWidget);
    accuracy = 12.5;
    await tapText(tester, find.text('다시 확인'));
    expect(find.text('회사에서 약 56m 거리예요. 출근할 수 있어요.'), findsOneWidget);

    // 앱에서는 가까워도 서버가 거절하면 출근되지 않는다
    server.tooFar = true;
    await tapText(tester, find.text('출근하기').last);
    expect(find.text('회사에서 약 320m 떨어져 있습니다. 100m 안에서 출근해주세요.'), findsOneWidget);
    expect(server.bodies['POST /attendance/check-in'], {
      'location': {'latitude': 37.5005, 'longitude': 127.0, 'accuracy': 12.5},
    });
    await waitForMessage(tester);
    server.tooFar = false;
    await scrollTo(tester, find.text('출근 전'), -100);
    await tapText(tester, find.text('출근하기'));
    await tapText(tester, find.text('출근하기').last);
    await waitForMessage(tester);
    await scrollTo(tester, find.text('근무 중'), -100);
    expect(find.text('근무 중'), findsOneWidget);
  });

  testWidgets('사장이 현재 위치와 거리로 출근 위치를 정하고 끈다', (tester) async {
    final server = FakeServer('ceo');
    var accuracy = 1500.0;
    await open(tester, server, locate: () async => (latitude: 37.5, longitude: 127.25, accuracy: accuracy));
    await login(tester);
    Future<void> openScreen() async {
      await scrollTo(tester, find.text('출근 위치'), 200);
      await tapText(tester, find.text('출근 위치'));
    }

    await openScreen();
    expect(find.textContaining('아직 정하지 않아서'), findsOneWidget);
    await tapText(tester, find.text('저장하기'));
    expect(server.requests, isNot(contains('PATCH /company')));
    await tapText(tester, find.text('현재 위치를 회사로 지정'));
    expect(find.textContaining('위치가 정확하지 않아요.'), findsOneWidget);
    await waitForMessage(tester);
    accuracy = 12.5;
    await tapText(tester, find.text('현재 위치를 회사로 지정'));
    expect(find.textContaining('오차는 약 13m'), findsOneWidget);
    await tapText(tester, find.text('200m'));
    await tapText(tester, find.text('저장하기'));
    expect(server.workplace, {'latitude': 37.5, 'longitude': 127.25, 'radius': 200});
    await waitForMessage(tester);

    await openScreen();
    expect(find.text('회사 위치가 정해져 있어요.'), findsOneWidget);
    await tapText(tester, find.text('위치 제한 끄기'));
    expect(server.workplace, isNull);
  });

  testWidgets('출근이 실패하면 출근 전으로 남고 이유를 보여준다', (tester) async {
    final server = FakeServer('employee');
    await open(tester, server);
    await login(tester);
    await tapText(tester, find.text('출근하기'));
    server.offline = true;
    await tapText(tester, find.text('출근하기').last);
    expect(find.text(ApiException.offline.message), findsOneWidget);
    expect(find.text('출근 처리가 완료되었어요 🎉'), findsNothing);
    await scrollTo(tester, find.text('출근 전'), -100);
    expect(find.text('출근 전'), findsOneWidget);
  });

  testWidgets('비밀번호가 틀리면 로그인 화면에 남는다', (tester) async {
    await open(tester, FakeServer('employee'));
    await login(tester, password: 'wrong');
    expect(find.text('아이디 또는 비밀번호가 맞지 않습니다.'), findsOneWidget);
    expect(find.text('시작하기'), findsOneWidget);
  });

  testWidgets('자동 로그인을 고른 경우에만 토큰을 저장하고 로그아웃하면 지운다', (tester) async {
    final store = MemoryStore();
    await open(tester, FakeServer('employee'), store: store);
    await login(tester);
    expect(store.token, isNull);
    await tester.tap(find.byTooltip('내 정보'));
    await tester.pumpAndSettle();
    await tapText(tester, find.text('로그아웃'));

    await tapText(tester, find.text('자동 로그인'));
    await login(tester);
    expect(store.token, 'token-1');
    await tester.tap(find.byTooltip('내 정보'));
    await tester.pumpAndSettle();
    await tapText(tester, find.text('로그아웃'));
    expect(store.token, isNull);
    expect(find.text('시작하기'), findsOneWidget);
  });

  testWidgets('저장된 토큰으로 바로 들어가고, 만료되면 로그인으로 돌아간다', (tester) async {
    final server = FakeServer('employee');
    final store = MemoryStore('token-1');
    await open(tester, server, store: store);
    expect(find.text('출근 전'), findsOneWidget);
    server.expired = true;
    await tapText(tester, find.text('기록'));
    expect(find.text('시작하기'), findsOneWidget);
    expect(find.text('로그인이 만료됐어요. 다시 로그인해주세요.'), findsOneWidget);
    expect(store.token, isNull);
  });

  testWidgets('서버가 꺼져 있어도 저장된 토큰은 지우지 않는다', (tester) async {
    final store = MemoryStore('token-1');
    await open(tester, FakeServer('employee')..offline = true, store: store);
    expect(find.text('시작하기'), findsOneWidget);
    expect(store.token, 'token-1');
  });

  testWidgets('가입 내용을 확인하고 서버로 보낸다', (tester) async {
    final server = FakeServer('employee');
    await open(tester, server, size: const Size(390, 1400));
    await tapText(tester, find.text('회원가입'));
    await tapText(tester, find.text('직원'));
    final values = ['HNH-TESTCODE', 'hong1', 'short', '홍길동', '01012345678'];
    for (var i = 0; i < values.length; i++) {
      await tester.enterText(find.byType(TextField).at(i), values[i]);
    }
    await tapText(tester, find.text('가입 완료하기'));
    expect(find.text('비밀번호는 8자 이상 입력해주세요.'), findsOneWidget);
    expect(server.requests, isNot(contains('POST /auth/signup')));

    await waitForMessage(tester);
    await tester.enterText(find.byType(TextField).at(2), 'long-enough');
    await tapText(tester, find.text('가입 완료하기'));
    expect(find.text('성별을 선택해주세요.'), findsOneWidget);
    expect(server.requests, isNot(contains('POST /auth/signup')));

    await waitForMessage(tester);
    await tapText(tester, find.text('여성'));
    await tapText(tester, find.text('가입 완료하기'));
    expect(server.bodies['POST /auth/signup'], {
      'role': 'employee',
      'companyCode': 'HNH-TESTCODE',
      'loginId': 'hong1',
      'password': 'long-enough',
      'name': '홍길동',
      'gender': 'female',
      'phone': '01012345678',
    });
    expect(find.text('출근 전'), findsOneWidget);
  });

  for (final size in [phone, desktop]) {
    testWidgets('직원이 없는 새 회사도 열린다 (${size.width.toInt()})', (tester) async {
      await open(tester, FakeServer('ceo')..staff = [], size: size);
      await login(tester);
      expect(find.text('아직 가입한 직원이 없어요. 아래에서 초대해보세요.'), findsOneWidget);
      await ceoMenu(tester, '직원 관리');
      expect(find.text('아직 가입한 직원이 없어요'), findsOneWidget);
    });
  }

  testWidgets('상태 필터가 좌석과 표에 함께 적용된다', (tester) async {
    await open(tester, FakeServer('ceo'), size: desktop);
    await login(tester);
    await tapText(tester, find.text('미출근').first);
    Finder inTable(String text) => find.descendant(of: find.byType(Table), matching: find.text(text));
    expect(inTable('직원 1'), findsOneWidget);
    expect(inTable('직원 3'), findsNothing);
    expect(tester.widget<SeatMap>(find.byType(SeatMap)).filter, EmployeeStatus.absent);
  });

  testWidgets('회사 코드를 보여주고 직원을 삭제한다', (tester) async {
    final server = FakeServer('ceo');
    await open(tester, server);
    await login(tester);
    await scrollTo(tester, find.text('직원 초대하기'), 200);
    await tapText(tester, find.text('직원 초대하기'));
    expect(find.text('HNH-TESTCODE'), findsOneWidget);
    await tapText(tester, find.text('확인'));
    await ceoMenu(tester, '직원 관리');
    await tester.tap(find.byTooltip('직원 1 삭제'));
    await tester.pumpAndSettle();
    await tapText(tester, find.text('삭제'));
    expect(server.requests, contains('DELETE /company/employees/1'));
    expect(find.text('직원 1'), findsNothing);
  });

  testWidgets('공지를 끝까지 이어서 불러오고, 실패하면 다시 시도한다', (tester) async {
    final server = FakeServer('employee');
    await open(tester, server);
    await login(tester);
    await tapText(tester, find.text('공지사항'));
    server.noticesDown = true;
    await scrollTo(tester, find.text('다시 시도'), 300);
    server.noticesDown = false;
    await tapText(tester, find.text('다시 시도'));
    await scrollTo(tester, find.text('공지 1'), 300);
    expect(find.text('공지 1'), findsOneWidget);
    // 홈 1번, 첫 쪽, 실패, 다시 시도, 마지막 쪽
    expect(server.requests.where((r) => r == 'GET /notices'), hasLength(5));
  });

  testWidgets('공지를 등록하고 삭제한다', (tester) async {
    final server = FakeServer('ceo');
    await open(tester, server);
    await login(tester);
    await ceoMenu(tester, '공지사항');
    await tapText(tester, find.text('공지 등록'));
    await tester.enterText(find.byType(TextField).at(0), ' 워크샵 안내 ');
    await tester.enterText(find.byType(TextField).at(1), '첫 줄\n둘째 줄');
    server.offline = true;
    await tapText(tester, find.text('등록 완료'));
    expect(find.text(ApiException.offline.message), findsOneWidget);
    expect(find.text('첫 줄\n둘째 줄'), findsOneWidget); // 쓰던 내용은 남는다
    server.offline = false;
    await waitForMessage(tester);
    await tapText(tester, find.text('등록 완료'));
    expect(server.bodies['POST /notices'], {'title': '워크샵 안내', 'content': '첫 줄\n둘째 줄'});
    expect(find.text('워크샵 안내'), findsOneWidget);

    await waitForMessage(tester);
    await tester.tap(find.byTooltip('공지 45 삭제'));
    await tester.pumpAndSettle();
    await tapText(tester, find.text('삭제'));
    expect(find.text('공지 45'), findsNothing);
    expect(find.text('공지 44'), findsOneWidget);
  });

  testWidgets('홈에 최근 공지 3개가 나오고, 공지를 못 불러와도 출근할 수 있다', (tester) async {
    final server = FakeServer('employee');
    await open(tester, server);
    await login(tester);
    await scrollTo(tester, find.text('공지 43'), 200);
    expect(find.text('공지 42'), findsNothing);
    await tapText(tester, find.text('기록'));
    server.noticesDown = true;
    await tapText(tester, find.text('홈'));
    expect(find.text('출근하기'), findsOneWidget);
    await scrollTo(tester, find.textContaining('공지사항을 불러오지 못했어요'), 200);
  });

  testWidgets('공지가 없는 회사도 열린다', (tester) async {
    await open(tester, FakeServer('ceo')..notices = []);
    await login(tester);
    await ceoMenu(tester, '공지사항');
    expect(find.text('등록된 공지사항이 없습니다.'), findsOneWidget);
  });

  testWidgets('연차를 신청하고 대기 중에 취소한다', (tester) async {
    final server = FakeServer('employee');
    await open(tester, server);
    await login(tester);
    await tapText(tester, find.text('신청'));
    expect(find.textContaining('신청한 내역이 없어요.'), findsOneWidget);
    await tapText(tester, find.text('새 신청'));
    expect(find.text('종료일'), findsOneWidget);
    await tester.tap(find.byTooltip('다음 날').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), ' 여행 ');
    await tapText(tester, find.text('신청하기'));
    final today = koreaNow();
    expect(server.bodies['POST /requests'], {
      'kind': 'leave',
      'startDate': dateKey(today),
      'endDate': dateKey(DateTime.utc(today.year, today.month, today.day + 1)),
      'reason': '여행',
    });
    expect(find.text('대기 중'), findsOneWidget);
    await waitForMessage(tester);
    await tapText(tester, find.text('신청 취소'));
    await tapText(tester, find.text('신청 취소').last);
    expect(server.requests, contains('DELETE /requests/1'));
    expect(find.text('대기 중'), findsNothing);
  });

  testWidgets('종료일이 빠르거나 정정 시각이 없으면 보내지 않는다', (tester) async {
    final server = FakeServer('employee');
    await open(tester, server);
    await login(tester);
    await tapText(tester, find.text('신청'));
    await tapText(tester, find.text('새 신청'));
    await tester.tap(find.byTooltip('이전 날').last);
    await tester.pumpAndSettle();
    await tapText(tester, find.text('신청하기'));
    expect(find.text('종료일이 시작일보다 빨라요.'), findsOneWidget);
    await waitForMessage(tester);
    await tapText(tester, find.text('기록 정정'));
    expect(find.text('종료일'), findsNothing);
    await tapText(tester, find.text('신청하기'));
    expect(find.text('출근과 퇴근 시각을 모두 골라주세요.'), findsOneWidget);
    expect(server.requests, isNot(contains('POST /requests')));
  });

  testWidgets('기록에서 정정을 신청하면 지금 시각이 채워지고, 달력에 휴가가 나온다', (tester) async {
    final now = koreaNow();
    final month = dateKey(now).substring(0, 7);
    final server = FakeServer('employee')
      ..plans = [
        {'kind': 'leave', 'startDate': '$month-03', 'endDate': '$month-04'},
        {'kind': 'half_pm', 'startDate': '$month-01', 'endDate': '$month-01'},
      ];
    await open(tester, server);
    await login(tester);
    await tapText(tester, find.text('기록'));
    expect(find.text('휴가'), findsNWidgets(2));
    await tapText(tester, find.text('1'));
    expect(find.text('오후 반차'), findsOneWidget);
    await scrollTo(tester, find.text('기록 정정 신청'), 100);
    await tapText(tester, find.text('기록 정정 신청'));
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('18:00'), findsOneWidget);
    await tapText(tester, find.text('18:00'));
    expect(find.text('퇴근 시각'), findsOneWidget);
    await tapText(tester, find.text('확인'));
    await tapText(tester, find.text('신청하기'));
    expect(server.bodies['POST /requests'], {
      'kind': 'correction',
      'date': '$month-01',
      'checkIn': '09:00',
      'checkOut': '18:00',
      'reason': '',
    });
  });

  for (final size in [phone, desktop]) {
    testWidgets('사장이 신청을 승인하고 승인을 취소한다 (${size.width.toInt()})', (tester) async {
      final server = FakeServer('ceo')
        ..work = [FakeServer.request(1, 'leave'), FakeServer.request(2, 'correction')];
      await open(tester, server, size: size);
      await login(tester);
      await tapText(tester, find.text('확인할 신청 2건'));
      expect(find.text('직원 1 · 연차'), findsOneWidget);
      expect(find.text('09:40 - --:--'), findsOneWidget);
      expect(find.text('09:00 - 18:00'), findsOneWidget);
      await tapText(tester, find.text('승인').first);
      expect(server.bodies['PATCH /company/requests/1'], {'status': 'approved'});
      expect(find.text('직원 1 · 연차'), findsNothing);
      await waitForMessage(tester);
      await tapText(tester, find.text('처리 완료'));
      await tapText(tester, find.text('승인 취소'));
      await tapText(tester, find.text('승인 취소').last);
      expect(server.bodies['PATCH /company/requests/1'], {'status': 'rejected'});
      expect(find.text('거절'), findsOneWidget);
    });
  }

  testWidgets('승인된 휴가와 외근이 현황과 기록에 나온다', (tester) async {
    await open(tester, FakeServer('ceo')..staffPlans = ['half_am'], size: desktop);
    await login(tester);
    Finder inTable(String text) => find.descendant(of: find.byType(Table), matching: find.text(text));
    expect(inTable('휴가'), findsOneWidget);
    expect(inTable('오전반차'), findsOneWidget);
    // 메모에 상태와 같은 말을 되풀이하지 않는다
    expect(inTable('외근'), findsOneWidget);
    expect(find.text('오늘 10명 중 8명이 일하고 있어요'), findsOneWidget);
    await ceoMenu(tester, '직원 기록');
    expect(inTable('오전반차'), findsOneWidget);
  });

  testWidgets('사장이 임시 비밀번호를 만들어 한 번 보여준다', (tester) async {
    final server = FakeServer('ceo');
    await open(tester, server);
    await login(tester);
    await ceoMenu(tester, '직원 관리');
    await tapText(tester, find.text('직원 1'));
    await tapText(tester, find.text('임시 비밀번호 만들기'));
    expect(server.requests, isNot(contains('POST /company/employees/1/password-reset')));
    await tapText(tester, find.text('만들기'));
    expect(find.text('hong1'), findsOneWidget);
    expect(find.text('abcde23456'), findsOneWidget);
    await tapText(tester, find.text('확인'));
    expect(find.text('abcde23456'), findsNothing);
  });

  testWidgets('임시 비밀번호로 들어오면 새 비밀번호를 정해야 홈이 열린다', (tester) async {
    final server = FakeServer('employee')..temporary = true;
    await open(tester, server);
    await login(tester);
    expect(find.text('새 비밀번호 정하기'), findsOneWidget);
    expect(server.requests, isNot(contains('GET /attendance/today')));

    Future<void> submit(String current, String next, String repeat, String message) async {
      for (final (i, value) in [current, next, repeat].indexed) {
        await tester.enterText(find.byType(TextField).at(i), value);
      }
      await tapText(tester, find.text('비밀번호 바꾸기'));
      expect(find.text(message), findsOneWidget);
      await waitForMessage(tester);
    }

    await submit('right-pass', 'short', 'short', '새 비밀번호는 8자 이상 입력해주세요.');
    await submit('right-pass', 'new-pass-1', 'new-pass-2', '새 비밀번호가 서로 달라요.');
    expect(server.requests, isNot(contains('POST /me/password')));
    await submit('wrong', 'new-pass-1', 'new-pass-1', '지금 비밀번호가 맞지 않습니다.');
    expect(find.text('새 비밀번호 정하기'), findsOneWidget);
    await submit('right-pass', 'new-pass-1', 'new-pass-1', '비밀번호를 바꿨어요.');
    expect(server.bodies['POST /me/password'], {'currentPassword': 'right-pass', 'newPassword': 'new-pass-1'});
    expect(find.text('출근 전'), findsOneWidget);
  });

  testWidgets('임시 비밀번호 화면에서 뒤로 가면 로그아웃된다', (tester) async {
    final store = MemoryStore('token-1');
    await open(tester, FakeServer('employee')..temporary = true, store: store);
    expect(find.text('새 비밀번호 정하기'), findsOneWidget);
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(store.token, isNull);
    await tapText(tester, find.text('비밀번호 찾기'));
    expect(find.textContaining('사장님께 임시 비밀번호를 요청하세요.'), findsOneWidget);
  });

  testWidgets('내 정보에서 비밀번호를 바꾸고 돌아온다', (tester) async {
    final server = FakeServer('employee');
    await open(tester, server);
    await login(tester);
    await tester.tap(find.byTooltip('내 정보'));
    await tester.pumpAndSettle();
    await tapText(tester, find.text('비밀번호 변경'));
    for (final (i, value) in ['right-pass', 'new-pass-1', 'new-pass-1'].indexed) {
      await tester.enterText(find.byType(TextField).at(i), value);
    }
    await tapText(tester, find.text('비밀번호 바꾸기'));
    expect(find.text('비밀번호를 바꿨어요.'), findsOneWidget);
    expect(find.text('출근 전'), findsOneWidget);
  });

  testWidgets('연락처를 서버에 저장한다', (tester) async {
    final server = FakeServer('employee');
    await open(tester, server);
    await login(tester);
    await tester.tap(find.byTooltip('내 정보'));
    await tester.pumpAndSettle();
    await tapText(tester, find.text('수정'));
    await tester.enterText(find.byType(TextField).at(0), '01099998888');
    await tapText(tester, find.text('저장하기'));
    expect(server.bodies['PATCH /me'], {'phone': '01099998888', 'email': null});
    expect(find.text('01099998888'), findsOneWidget);
  });

  testWidgets('내 정보에서 성별을 바꾸면 그림도 바뀐다', (tester) async {
    final server = FakeServer('employee');
    await open(tester, server);
    await login(tester);
    Gender shown() => tester.widget<OfficeScene>(find.byType(OfficeScene)).look.gender;
    expect(shown(), Gender.male);
    await tester.tap(find.byTooltip('내 정보'));
    await tester.pumpAndSettle();
    expect(find.text('성별'), findsOneWidget);
    await tapText(tester, find.text('수정'));
    await tapText(tester, find.text('여성'));
    await tapText(tester, find.text('저장하기'));
    expect(server.bodies['PATCH /me'], {'phone': '01012345678', 'email': null, 'gender': 'female'});
    expect(find.text('여성'), findsOneWidget);
    expect(shown(), Gender.female);
  });

  test('옷은 하루 동안 같고 날짜와 사람에 따라 달라진다', () {
    final day = DateTime(2026, 12, 26, 9);
    Object clothes(int id, DateTime day) {
      final look = PersonLook.of(id, Gender.female, day);
      return (look.top, look.pants);
    }

    expect(clothes(7, day), clothes(7, DateTime(2026, 12, 26, 18)));
    expect({for (var i = 0; i < 30; i++) clothes(7, day.add(Duration(days: i)))}.length, greaterThan(8));
    expect({for (var id = 1; id <= 30; id++) clothes(id, day)}.length, greaterThan(8));
  });

  test('근무 시간은 서버와 같게 계산하고 한국 시각으로 보여준다', () {
    WorkDay day(String checkIn, String? checkOut, [String status = 'done']) => WorkDay.fromJson({
          'date': '2026-12-21',
          'status': status,
          'checkIn': checkIn,
          'checkOut': checkOut,
          'late': false,
          'breakMinutes': 60,
        });
    final now = koreaNow();
    final full = day('2026-12-20T23:52:00.000Z', '2026-12-21T09:04:00.000Z');
    expect(clockText(full.start), '08:52');
    expect(clockText(full.end), '18:04');
    expect(full.worked(now), const Duration(hours: 8, minutes: 12));
    expect(day('2026-12-21T00:00:00.000Z', '2026-12-21T04:30:00.000Z').worked(now), const Duration(hours: 4));
    expect(day('2026-12-21T00:00:00.000Z', null, 'missing_checkout').worked(now), isNull);
  });
}
