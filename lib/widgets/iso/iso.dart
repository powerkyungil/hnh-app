import 'dart:ui';
import '../app_icon.dart';

/// 아이소메트릭 투영과 SVG 도형.
/// x = (x - y) * 0.866 * s, y = (x + y) * 0.5 * s - z * s
class Iso {
  final double originX;
  final double originY;
  final double s;
  const Iso(this.originX, this.originY, this.s);

  Offset at(double x, double y, [double z = 0]) =>
      Offset(originX + (x - y) * 0.866 * s, originY + (x + y) * 0.5 * s - z * s);

  String poly(List<Offset> points, Color fill, {Color? stroke}) =>
      '<polygon points="${points.map((p) => '${n(p.dx)},${n(p.dy)}').join(' ')}" '
      'fill="${svgColor(fill)}"${stroke == null ? '' : ' stroke="${svgColor(stroke)}"'}/>';

  /// 바닥에 평행한 면
  String flat(double x1, double y1, double x2, double y2, double z, Color fill, {Color? stroke}) =>
      poly([at(x1, y1, z), at(x2, y1, z), at(x2, y2, z), at(x1, y2, z)], fill, stroke: stroke);

  /// x가 일정한 세로 면
  String wallX(double x, double y1, double y2, double z1, double z2, Color fill) =>
      poly([at(x, y1, z1), at(x, y2, z1), at(x, y2, z2), at(x, y1, z2)], fill);

  /// y가 일정한 세로 면
  String wallY(double y, double x1, double x2, double z1, double z2, Color fill) =>
      poly([at(x1, y, z1), at(x2, y, z1), at(x2, y, z2), at(x1, y, z2)], fill);

  /// 윗면, 왼쪽, 오른쪽을 3단계 명암으로 칠한 상자
  String box(double x1, double y1, double x2, double y2, double z1, double z2, IsoShade c) =>
      wallY(y2, x1, x2, z1, z2, c.left) +
      wallX(x2, y1, y2, z1, z2, c.right) +
      flat(x1, y1, x2, y2, z2, c.top);

  String person(double x, double y, double scale) {
    final p = at(x, y);
    final shirt = svgColor(IsoShade.work.left);
    final skin = svgColor(IsoShade.wait.top);
    final hair = svgColor(IsoShade.outline);
    return '<g transform="translate(${n(p.dx)} ${n(p.dy)}) scale(${n(scale)})">'
        '<path d="M-10 -2V-18A10 10 0 0 1 10 -18V-2A10 5.5 0 0 1 -10 -2Z" fill="$shirt"/>'
        '<circle cx="0" cy="-34" r="8.5" fill="$skin"/>'
        '<path d="M-8.5 -35A8.5 8.5 0 0 1 8.5 -35Q3 -37 0 -40Q-3 -36 -8.5 -35Z" fill="$hair"/></g>';
  }

  static String n(double v) => v.toStringAsFixed(1);
}

/// 그림 전용 3단계 명암
class IsoShade {
  final Color top;
  final Color left;
  final Color right;
  const IsoShade(this.top, this.left, this.right);

  static const outline = Color(0xFF1F1D1A);
  static const work = IsoShade(Color(0xFFCBE0AE), Color(0xFFA9C586), Color(0xFF8DAE66));
  static const field = IsoShade(Color(0xFFD9CCEA), Color(0xFFBBA9D4), Color(0xFFA390C0));
  static const wait = IsoShade(Color(0xFFF3DFBD), Color(0xFFE3C893), Color(0xFFCDAF76));
  static const absent = IsoShade(Color(0xFFF0C9C5), Color(0xFFDDA59F), Color(0xFFC98A83));
  static const room = IsoShade(Color(0xFFFBF7F0), Color(0xFFEADFCD), Color(0xFFDCCDB5));
  static const floorEdge = Color(0xFFD3C3AA);
  static const rug = Color(0xFFE6DFEE);
  static const rugLine = Color(0xFFB9ABCB);
  static const screenOff = Color(0xFF5C564D);
  static const morning = Color(0xFFE4EEF5);
  static const evening = Color(0xFF6F6390);
}
