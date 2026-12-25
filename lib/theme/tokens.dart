import 'package:flutter/material.dart';

/// 앱 전체에서 쓰는 색상. 화면 코드에서는 이 값만 사용한다.
abstract final class AppColors {
  static const background = Color(0xFFF5EDE2);
  static const panel = Color(0xFFFBF7F0);
  static const ink = Color(0xFF1F1D1A);
  static const inkSoft = Color(0xFF5C564D);
  static const line = Color(0xFFD6C8B2);

  /// 근무, 주요 버튼
  static const work = Color(0xFFCBE0AE);

  /// 외근, 선택
  static const select = Color(0xFFD9CCEA);

  /// 휴가, 지각, 대기
  static const wait = Color(0xFFF3DFBD);

  /// 미출근, 삭제
  static const absent = Color(0xFFF0C9C5);
}

abstract final class AppSizes {
  static const strongLine = 1.5;
  static const thinLine = 1.0;
  static const controlRadius = 9.0;
  static const panelRadius = 12.0;
  static const touch = 44.0;
  static const page = 20.0;

  /// 직원 앱과 입력 화면의 최대 너비
  static const phoneWidth = 480.0;

  /// 이 너비부터 관리자 메뉴를 옆에 둔다
  static const wide = 900.0;
  static const shadow = Offset(2, 3);
}

abstract final class AppText {
  static const _sans = 'IBMPlexSansKR';

  static TextStyle _style(double size, FontWeight weight, Color color, double height) => TextStyle(
        fontFamily: _sans,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );

  static final title = _style(26, FontWeight.w600, AppColors.ink, 1.35);
  static final heading = _style(17, FontWeight.w600, AppColors.ink, 1.4);
  static final button = _style(16, FontWeight.w600, AppColors.ink, 1.3);
  static final body = _style(15, FontWeight.w400, AppColors.ink, 1.55);
  static final strong = _style(15, FontWeight.w600, AppColors.ink, 1.45);
  static final caption = _style(14, FontWeight.w400, AppColors.inkSoft, 1.45);
  static final label = _style(14, FontWeight.w600, AppColors.ink, 1.4);

  /// 숫자와 시각. 함께 쓰는 한글은 Nanum Gothic Coding으로 표시된다.
  static TextStyle mono(double size, {Color color = AppColors.ink}) => TextStyle(
        fontFamily: 'JetBrainsMono',
        fontFamilyFallback: const ['NanumGothicCoding'],
        fontVariations: const [FontVariation('wght', 700)],
        fontWeight: FontWeight.w700,
        fontSize: size,
        color: color,
        height: 1.25,
      );
}
