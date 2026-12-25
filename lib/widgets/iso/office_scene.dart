import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../data/attendance.dart';
import '../app_icon.dart';
import 'iso.dart';
import 'person.dart';

/// 근무 상태에 따라 사람 위치, 창밖, 문, 화면이 바뀌는 사무실 그림
class OfficeScene extends StatelessWidget {
  final WorkStatus status;
  final PersonLook look;
  const OfficeScene({super.key, required this.status, required this.look});

  String get _label => switch (status) {
        WorkStatus.before => '직원이 사무실 문 앞에 서 있는 그림',
        WorkStatus.working => '직원이 책상 앞에서 일하는 그림',
        WorkStatus.done => '해가 진 뒤 직원이 문으로 나가는 그림',
      };

  String _svg() {
    const iso = Iso(160, 66, 22);
    final working = status == WorkStatus.working;
    final window = switch (status) {
      WorkStatus.before => IsoShade.morning,
      WorkStatus.working => IsoShade.wait.top,
      WorkStatus.done => IsoShade.evening,
    };
    final door = working ? IsoShade.room.top : IsoShade.work.left;
    final screen = working ? IsoShade.work.top : IsoShade.screenOff;
    const wall = 2.59;
    final clock = iso.at(5.05, 0, 1.57);
    final knob = iso.at(3.62, 0, .74);

    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 320 212" '
        'stroke="${svgColor(IsoShade.outline)}" stroke-width="1.5" stroke-linejoin="round" stroke-linecap="round">'
        '${iso.box(0, 0, 6, 6, -.41, 0, const IsoShade(Color(0xFFFBF7F0), IsoShade.floorEdge, IsoShade.floorEdge))}'
        '${iso.flat(1, 1, 5, 5, 0, IsoShade.rug, stroke: IsoShade.rugLine)}'
        '${iso.wallX(0, 0, 6, 0, wall, IsoShade.room.left)}'
        '${iso.wallY(0, 0, 6, 0, wall, IsoShade.room.right)}'
        // 창문
        '${iso.wallX(0, 1.5, 3, 1, 2.1, window)}'
        '${iso.wallX(0, 3, 4.5, 1, 2.1, window)}'
        // 문
        '${iso.wallY(0, 2, 4, 0, 2.3, door)}'
        '<path d="M${Iso.n(knob.dx)} ${Iso.n(knob.dy)}v5" fill="none" stroke-width="2.5"/>'
        // 벽시계
        '<ellipse cx="${Iso.n(clock.dx)}" cy="${Iso.n(clock.dy)}" rx="7" ry="9" fill="${svgColor(IsoShade.room.top)}"/>'
        '<path d="M${Iso.n(clock.dx)} ${Iso.n(clock.dy - 5)}v5l3 3" fill="none"/>'
        // 문 앞의 사람은 책상보다 뒤에 있다
        '${working ? '' : personSvg(status == WorkStatus.done ? PersonPose.leaving : PersonPose.arriving, look, iso.at(3.05, 1.9), .6)}'
        // 책상과 노트북
        '${iso.box(.8, 2.5, 2.2, 5, 0, 1, IsoShade.wait)}'
        '${iso.wallX(1.2, 3.2, 4.4, 1, 1.77, screen)}'
        '${iso.flat(1.2, 3.2, 2, 4.4, 1, IsoShade.room.top)}'
        '${working ? personSvg(PersonPose.sitting, look, iso.at(3.15, 4.1), .6) : ''}'
        // 사물함
        '${iso.box(4.5, 1.6, 5.1, 2.2, 0, 1.6, IsoShade.work)}'
        '</svg>';
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 320 / 212,
        child: SvgPicture.string(_svg(), semanticsLabel: _label),
      );
}
