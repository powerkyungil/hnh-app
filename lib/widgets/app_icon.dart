import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/tokens.dart';

/// 24x24 선 아이콘. 값은 SVG path 데이터다.
enum AppIcons {
  profile('M12 4a4 4 0 1 0 0 8a4 4 0 0 0 0-8M4.5 20c.8-4 3.8-6 7.5-6s6.7 2 7.5 6'),
  left('M15 5l-7 7 7 7'),
  right('M9 5l7 7-7 7'),
  down('M5 9l7 7 7-7'),
  up('M5 15l7-7 7 7'),
  trash('M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13M10 11v5M14 11v5'),
  copy('M9 9h11v11H9zM5 15H4V4h11v1'),
  plus('M12 5v14M5 12h14'),
  search('M11 4a7 7 0 1 0 0 14a7 7 0 0 0 0-14M16 16l4.5 4.5'),
  calendar('M4 6h16v14H4zM4 10.5h16M8 3.5v4M16 3.5v4');

  const AppIcons(this.path);
  final String path;
}

class AppIcon extends StatelessWidget {
  final AppIcons icon;
  final double size;
  const AppIcon(this.icon, {super.key, this.size = 20});

  @override
  Widget build(BuildContext context) => SvgPicture.string(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
        'stroke="${svgColor(AppColors.ink)}" stroke-width="1.8" stroke-linecap="round" '
        'stroke-linejoin="round"><path d="${icon.path}"/></svg>',
        width: size,
        height: size,
        excludeFromSemantics: true,
      );
}

String svgColor(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
