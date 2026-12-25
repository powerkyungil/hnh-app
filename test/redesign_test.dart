import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hnh_app/data/attendance.dart';
import 'package:hnh_app/data/employee.dart';
import 'package:hnh_app/main.dart';
import 'package:hnh_app/screens/ceo/ceo_home_view.dart';
import 'package:hnh_app/theme/app_theme.dart';
import 'package:hnh_app/widgets/iso/seat_map.dart';

Future<void> openApp(WidgetTester tester, Size size, String id) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MyApp());
  await tester.enterText(find.byType(TextField).first, id);
  await tester.ensureVisible(find.text('시작하기'));
  await tester.tap(find.text('시작하기'));
  await tester.pumpAndSettle();
}

Employee person(String name, EmployeeStatus status) => Employee(
      id: name,
      name: name,
      team: '팀',
      rank: '사원',
      joinDate: '',
      phone: '',
      email: '',
      status: status,
    );

void main() {
  const phone = Size(390, 844);
  const desktop = Size(1440, 900);

  for (final size in [phone, desktop]) {
    final width = size.width.toInt();

    testWidgets('직원 화면이 넘치지 않는다 ($width)', (tester) async {
      await openApp(tester, size, 'hong');
      expect(find.text('출근 전'), findsOneWidget);
      await tester.tap(find.text('기록'));
      await tester.pumpAndSettle();
      expect(find.text('${DateTime.now().month}월 근무 기록'), findsOneWidget);
      await tester.tap(find.text('공지사항'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('공지사항 제목 1'));
      await tester.pump();
      expect(find.text('닫기'), findsOneWidget);
    });

    testWidgets('관리자 화면이 넘치지 않는다 ($width)', (tester) async {
      await openApp(tester, size, 'ceo');
      expect(find.text('오늘 10명 중 10명이 일하고 있어요'), findsOneWidget);
      await tester.tap(find.text('직원 기록').first);
      await tester.pumpAndSettle();
      expect(find.text('정상출근'), findsWidgets);
      await tester.tap(find.text('직원 관리').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('직원 1'));
      await tester.pumpAndSettle();
      expect(find.text('emp1@hnhtech.com'), findsOneWidget);
      await tester.tap(find.text('공지사항').first);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('공지 등록'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('등록 완료'));
      await tester.pump();
      expect(find.text('제목과 내용을 모두 입력해주세요.'), findsOneWidget);
    });
  }

  testWidgets('출근 전, 근무 중, 퇴근 완료 순서로 바뀌고 탭을 옮겨도 남는다', (tester) async {
    await openApp(tester, phone, 'hong');
    await tester.tap(find.text('출근하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('출근하기').last);
    await tester.pumpAndSettle();
    expect(find.text('근무 중'), findsOneWidget);
    expect(find.text('출근 처리가 완료되었어요 🎉'), findsOneWidget);

    await tester.pumpAndSettle(const Duration(seconds: 5));
    await tester.tap(find.text('기록'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('홈'));
    await tester.pumpAndSettle();
    expect(find.text('근무 중'), findsOneWidget);

    await tester.tap(find.text('퇴근하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('퇴근하기').last);
    await tester.pumpAndSettle();
    expect(find.text('퇴근 완료'), findsOneWidget);
    expect(find.text('오늘 근무 완료'), findsOneWidget);
  });

  testWidgets('상태 필터가 좌석과 표에 함께 적용된다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = desktop;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: CeoHomeView(
          employees: [
            person('가', EmployeeStatus.work),
            person('나', EmployeeStatus.leave),
            person('다', EmployeeStatus.absent),
          ],
          onNavigate: (_) {},
        ),
      ),
    ));
    expect(find.byType(Table), findsOneWidget);
    await tester.tap(find.text('휴가').first);
    await tester.pumpAndSettle();
    final inTable = find.descendant(of: find.byType(Table), matching: find.text('나'));
    expect(inTable, findsOneWidget);
    expect(find.descendant(of: find.byType(Table), matching: find.text('가')), findsNothing);
    expect(tester.widget<SeatMap>(find.byType(SeatMap)).filter, EmployeeStatus.leave);
  });

  test('근무 시간과 상태 계산', () {
    final monday = DateTime(2026, 12, 21, 9);
    final a = Attendance();
    expect(a.status(monday), WorkStatus.before);
    expect(a.dayOf(DateTime(2026, 12, 18), monday)!.worked(monday), const Duration(hours: 8, minutes: 10));
    expect(a.dayOf(DateTime(2026, 12, 20), monday), isNull);
    a.checkIn(monday);
    expect(a.current(monday.add(const Duration(minutes: 75)))!.worked(monday.add(const Duration(minutes: 75))),
        const Duration(minutes: 75));
    a.checkOut(DateTime(2026, 12, 21, 18));
    expect(a.status(DateTime(2026, 12, 21, 19)), WorkStatus.done);
    expect(a.status(DateTime(2026, 12, 22, 8)), WorkStatus.before);
  });
}
