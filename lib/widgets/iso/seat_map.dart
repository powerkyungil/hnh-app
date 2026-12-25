import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../data/employee.dart';
import '../../theme/tokens.dart';
import '../app_icon.dart';
import 'iso.dart';
import 'person.dart';

IsoShade shadeOf(EmployeeStatus status) => switch (status) {
      EmployeeStatus.work => IsoShade.work,
      EmployeeStatus.done => IsoShade.room,
      EmployeeStatus.field => IsoShade.field,
      EmployeeStatus.leave => IsoShade.wait,
      EmployeeStatus.absent => IsoShade.absent,
    };

/// 직원 수만큼 책상이 놓이는 좌석 그림. [filter]와 다른 상태는 흐려진다.
class SeatMap extends StatelessWidget {
  final List<Employee> employees;
  final EmployeeStatus? filter;

  /// 옷은 날마다 바뀐다.
  final DateTime day;
  const SeatMap({super.key, required this.employees, required this.day, this.filter});

  static const _columns = 4;
  static const _s = 24.25;
  static const _floorW = 14.2;

  @override
  Widget build(BuildContext context) {
    final rows = ((employees.length + _columns - 1) ~/ _columns).clamp(1, 1000);
    final floorD = rows * 3.5 - .2;
    final iso = Iso(floorD * .866 * _s + 22, 52, _s);
    final width = (_floorW + floorD) * .866 * _s + 44;
    final height = 52 + (_floorW + floorD) * .5 * _s + 18;

    double seatX(int i) => .9 + (i % _columns) * 3.5;
    double seatY(int i) => .9 + (i ~/ _columns) * 3.5;
    double opacity(int i) => filter == null || employees[i].status == filter ? 1 : .2;

    // 뒤쪽 책상부터 그린다
    final order = List.generate(employees.length, (i) => i)
      ..sort((a, b) => (seatX(a) + seatY(a)).compareTo(seatX(b) + seatY(b)));

    final svg = StringBuffer()
      ..write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${Iso.n(width)} ${Iso.n(height)}" '
          'stroke="${svgColor(IsoShade.outline)}" stroke-width="1.4" stroke-linejoin="round">')
      ..write(iso.box(0, 0, _floorW, floorD, -.4, 0,
          const IsoShade(Color(0xFFF5EDE2), IsoShade.floorEdge, IsoShade.floorEdge)))
      ..write(iso.wallX(0, 0, floorD, 0, 1.5, IsoShade.room.left))
      ..write(iso.wallY(0, 0, _floorW, 0, 1.5, IsoShade.room.right));
    for (final i in order) {
      final x = seatX(i), y = seatY(i);
      final here = employees[i].status == EmployeeStatus.work;
      svg
        ..write('<g opacity="${opacity(i)}">')
        ..write(iso.box(x, y, x + 1.9, y + 1.1, 0, .75, shadeOf(employees[i].status)))
        ..write(iso.wallY(y + .3, x + .5, x + 1.5, .75, 1.45,
            here ? IsoShade.room.top : IsoShade.screenOff))
        ..write(here ? personSvg(PersonPose.sitting, PersonLook.of(employees[i].id, employees[i].gender, day), iso.at(x + 1, y + 1.8), .45, mirrored: true) : '')
        ..write('</g>');
    }
    svg.write('</svg>');

    return Semantics(
      image: true,
      label: '직원 ${employees.length}명의 자리와 현재 상태를 보여주는 사무실 그림',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: width / height,
        child: LayoutBuilder(builder: (context, box) {
          final scale = box.maxWidth / width;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: SvgPicture.string(svg.toString())),
              for (final i in order)
                _name(employees[i].name, iso.at(seatX(i) + .9, seatY(i) + .3, 1.45) * scale,
                    opacity(i), scale),
            ],
          );
        }),
      ),
    );
  }

  Widget _name(String name, Offset at, double opacity, double scale) {
    final style = AppText.label.copyWith(fontSize: (13 * scale).clamp(10, 15), height: 1.2);
    return Positioned(
      left: at.dx - 50,
      width: 100,
      top: at.dy - style.fontSize! * 1.2 - 5 * scale,
      child: Opacity(
        opacity: opacity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              name,
              maxLines: 1,
              style: style.copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 3
                  ..strokeJoin = StrokeJoin.round
                  ..color = AppColors.background,
              ),
            ),
            Text(name, maxLines: 1, style: style),
          ],
        ),
      ),
    );
  }
}
