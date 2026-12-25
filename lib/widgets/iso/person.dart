import 'dart:math';
import 'dart:ui';
import '../../data/gender.dart';
import '../app_icon.dart';
import 'iso.dart';

enum PersonPose {
  /// 가방과 커피를 들고 서 있는 앞모습
  arriving,

  /// 의자에 앉아 왼쪽을 보고 일하는 옆모습
  sitting,

  /// 배낭을 메고 손을 흔드는 뒷모습
  leaving,
}

/// 그림에 나오는 사람의 모습
class PersonLook {
  final Gender gender;
  final ({String color, String shade}) top;
  final String pants;

  PersonLook._(Gender? gender, Random random)
    : gender = gender ?? Gender.male,
      top = _tops[random.nextInt(_tops.length)],
      pants = _pants[random.nextInt(_pants.length)];

  /// 옷은 날마다 바뀌고, 같은 날에는 누가 봐도 같다.
  factory PersonLook.of(int userId, Gender? gender, DateTime day) =>
      PersonLook._(gender, Random(userId * 100000 + DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/ 86400000));

  /// 누구도 아닌 사람
  factory PersonLook.random() {
    final random = Random();
    return PersonLook._(Gender.values[random.nextInt(Gender.values.length)], random);
  }

  static const _tops = [
    (color: '#A9C586', shade: '#8DAE66'),
    (color: '#EBC772', shade: '#CFA84E'),
    (color: '#E79C88', shade: '#CB7D69'),
    (color: '#93BCD9', shade: '#7099BA'),
    (color: '#7386B0', shade: '#586A93'),
    (color: '#F1E6D3', shade: '#D0BF9F'),
    (color: '#E6AEBD', shade: '#C98B9C'),
  ];
  static const _pants = ['#6A6F86', '#8C7360', '#C9B696', '#57544F'];
}

/// 사무실 그림에 들어가는 직원.
/// 발밑이 (0, 0)이고 키가 약 100인 좌표로 그린 뒤 [scale]로 줄인다.
String personSvg(PersonPose pose, PersonLook look, Offset foot, double scale, {bool mirrored = false}) {
  final body = switch (pose) {
    PersonPose.arriving => _arriving(look),
    PersonPose.sitting => _sitting(look),
    PersonPose.leaving => _leaving(look),
  };
  return '<g transform="translate(${Iso.n(foot.dx)} ${Iso.n(foot.dy)}) '
      'scale(${mirrored ? '-' : ''}$scale $scale)" stroke-width="2.1">$body</g>';
}

const _skin = '#F6D9BC';
const _skinShade = '#E6BC97';
const _hair = '#4B3A30';
const _hairLight = '#75594A';
const _shoes = '#3B3733';
const _bag = '#CDAF76';
const _bagLight = '#E3C893';
const _blush = '#EFA79C';

final _line = svgColor(IsoShade.outline);
final _paper = svgColor(IsoShade.room.top);
final _purple = svgColor(IsoShade.field.left);
final _purpleShade = svgColor(IsoShade.field.right);
final _purpleLight = svgColor(IsoShade.field.top);

const _shadow = '<ellipse cx="0" cy="0" rx="25" ry="9" fill="#1F1D1A" fill-opacity=".13" stroke="none"/>';

const _ears =
    '<circle cx="-13.5" cy="-79" r="3.2" fill="$_skin" stroke-width="2"/><circle cx="13.5" cy="-79" r="3.2" fill="$_skin" stroke-width="2"/>';

const _frontHair = '<path d="M-14.5 -80Q-19 -100 -1 -101Q5 -103 9 -99Q19 -96 14.5 -80Q14 -87 10 -90Q3 -86.5 -4 -91Q-11 -89 -14.5 -80Z" fill="$_hair"/>';
const _frontHairLong =
    '<path d="M-14 -72Q-20 -101 0 -102Q20 -101 14 -72Q14.5 -86 5 -94Q-2 -88.5 -10.5 -87.5Q-14 -82 -14 -72Z" fill="$_hair"/>';
const _sideHair = '<path d="M-14 -85Q-15 -98 -3 -100Q6 -103 13 -97Q19 -91 16.5 -79Q15 -71 9.5 -68.5Q8.5 -72 8 -76L1.5 -77Q2 -83 0 -87Q-7 -84 -14 -85Z" fill="$_hair"/>';
const _sideHairLong =
    '<path d="M-14 -84Q-15 -98 -3 -100.5Q7 -103 14 -97Q21 -90 20 -72Q20 -60 21 -52Q14 -48 7 -52Q9 -62 8 -75L1.5 -77Q2 -84 0 -88Q-7 -83 -14 -84Z" fill="$_hair"/>';
const _backHair = '<path d="M-14 -80Q-18 -101 0 -101.5Q18 -101 14 -80Q13 -68 0 -67.5Q-13 -68 -14 -80Z" fill="$_hair"/>';
const _backHairLong =
    '<path d="M-14 -82Q-18 -101 0 -101.5Q18 -101 14 -82Q19 -68 16 -57Q8 -53.5 0 -55Q-8 -53.5 -16 -57Q-19 -68 -14 -82Z" fill="$_hair"/>';

/// 눈꼬리의 속눈썹
const _frontLashes = '<path d="M-7 -79L-9.3 -79.8M7 -79L9.3 -79.8" fill="none" stroke-width="1.5"/>';
const _sideLash = '<path d="M-9.4 -79.6L-11.3 -80.6" fill="none" stroke-width="1.5"/>';

/// 테두리가 있는 팔이나 다리
String _limb(String path, String color, double width) =>
    '<path d="$path" fill="none" stroke="$_line" stroke-width="${width + 4}"/>'
    '<path d="$path" fill="none" stroke="$color" stroke-width="$width"/>';

String _hand(double x, double y) => '<circle cx="$x" cy="$y" r="3.6" fill="$_skin" stroke-width="2"/>';

String _standingLegs(PersonLook look) =>
    '<path d="M-14 -6H-2V0Q-2 2.5 -5 2.5H-13Q-17 2.5 -16.5 -1Z" fill="$_shoes"/>'
    '<path d="M14 -6H2V0Q2 2.5 5 2.5H13Q17 2.5 16.5 -1Z" fill="$_shoes"/>'
    '<path d="M-13 -38L-13.5 -5.5H-2.5L0 -26L2.5 -5.5H13.5L13 -38Z" fill="${look.pants}"/>';

String _arriving(PersonLook look) =>
    '$_shadow${_standingLegs(look)}'
    // 손에 든 가방
    '<path d="M-24 -26Q-24 -33 -19.5 -33Q-15 -33 -15 -26" fill="none"/>'
    '<rect x="-30" y="-26" width="21" height="16" rx="3" fill="$_bagLight"/>'
    '<path d="M-30 -20H-9" fill="none" stroke="$_bag" stroke-width="3"/>'
    '<rect x="-30" y="-26" width="21" height="16" rx="3" fill="none"/>'
    '${_limb('M-14 -56Q-19 -48 -19.5 -38', look.top.color, 6.5)}${_hand(-19.5, -33.5)}'
    // 목과 몸통
    '<path d="M-4.5 -70H4.5V-60H-4.5Z" fill="$_skinShade" stroke-width="2"/>'
    '<path d="M-11 -62.5Q-17.5 -60 -17 -50L-14.5 -34Q0 -30 14.5 -34L17 -50Q17.5 -60 11 -62.5Q0 -66 -11 -62.5Z" fill="${look.top.color}"/>'
    '<path d="M-6.5 -63.5L0 -47L6.5 -63.5Q0 -60 -6.5 -63.5Z" fill="$_paper" stroke-width="2"/>'
    '<path d="M0 -47V-32.5" fill="none" stroke-width="1.8"/>'
    '<path d="M-14.5 -37.5Q0 -33.5 14.5 -37.5" fill="none" stroke="${look.top.shade}" stroke-width="1.8"/>'
    // 사원증
    '<path d="M-5 -62L-1 -46M5 -62L-1 -46" fill="none" stroke="$_purpleShade" stroke-width="2"/>'
    '<rect x="-6" y="-47" width="10" height="11" rx="1.5" fill="$_paper" stroke-width="1.8"/>'
    '<path d="M-3 -40H1" fill="none" stroke-width="1.5"/><circle cx="-1" cy="-43.3" r="1.3" fill="$_purpleShade" stroke="none"/>'
    // 어깨로 내려온 긴 머리
    '${look.gender == Gender.female ? '<path d="M-13 -86Q-20 -68 -17 -51Q-12 -48 -8 -52Q-7 -62 -8 -72ZM13 -86Q20 -68 17 -51Q12 -48 8 -52Q7 -62 8 -72Z" fill="$_hair"/>' : ''}'
    // 커피를 든 팔
    '${_limb('M14 -56Q22 -47 20 -43Q17 -41 14 -46', look.top.color, 6.5)}'
    '<path d="M9 -60H19L17.5 -47H10.5Z" fill="$_paper" stroke-width="2"/>'
    '<path d="M9.7 -56.5H18.3L17.7 -51.5H10.3Z" fill="$_bag" stroke="none"/>'
    '<path d="M8 -61H20" fill="none" stroke-width="3"/>${_hand(14.5, -48)}'
    // 얼굴
    '${look.gender == Gender.male ? _ears : ''}'
    '<path d="M-13.5 -84Q-13.5 -66 0 -65.5Q13.5 -66 13.5 -84Q12 -96 0 -96Q-12 -96 -13.5 -84Z" fill="$_skin"/>'
    '${look.gender == Gender.female ? _frontHairLong : _frontHair}'
    '<path d="M-10 -94Q-6 -98 0 -97.5" fill="none" stroke="$_hairLight" stroke-width="2"/>'
    '<path d="M-8 -83.5Q-5.5 -85.3 -3.5 -84M8 -83.5Q5.5 -85.3 3.5 -84" fill="none" stroke="$_hair" stroke-width="1.6"/>'
    '<circle cx="-5.5" cy="-78.5" r="1.9" fill="$_line" stroke="none"/><circle cx="5.5" cy="-78.5" r="1.9" fill="$_line" stroke="none"/>'
    '<circle cx="-8.3" cy="-74" r="2.3" fill="$_blush" fill-opacity=".7" stroke="none"/><circle cx="8.3" cy="-74" r="2.3" fill="$_blush" fill-opacity=".7" stroke="none"/>'
    '${look.gender == Gender.female ? _frontLashes : ''}'
    '<path d="M-3.5 -72.5Q0 -69 3.5 -72.5" fill="none" stroke-width="1.8"/>';

String _sitting(PersonLook look) =>
    '<ellipse cx="0" cy="1" rx="24" ry="9" fill="#1F1D1A" fill-opacity=".13" stroke="none"/>'
    // 의자 다리
    '<path d="M2 -10L-13 -1M2 -10L17 -1M2 -10L3 4M2 -10V-22" fill="none" stroke-width="4"/>'
    // 의자 등받이와 방석
    '<path d="M11 -24L17 -32" fill="none" stroke-width="4"/>'
    '<path d="M13 -56Q19 -58 20 -52L21 -32Q21 -27 16 -28Q12 -28 12 -33Z" fill="$_purple"/>'
    '<rect x="-14" y="-29" width="31" height="8" rx="4" fill="$_purpleShade"/>'
    // 다리
    '<path d="M-23 -6H-11V1H-22Q-28 1 -27 -2Q-26 -4 -23 -6Z" fill="$_shoes"/>'
    '${_limb('M6 -34L-13 -35Q-16 -34 -16 -28V-9', look.pants, 9)}'
    // 몸통
    '<path d="M-2 -70H7V-60H-2Z" fill="$_skinShade" stroke-width="2"/>'
    '<path d="M-5 -61Q-12 -48 -8 -31Q3 -27 13 -31Q17 -48 11 -59Q3 -66 -5 -61Z" fill="${look.top.color}"/>'
    '<path d="M-8 -35Q3 -31 13.5 -35" fill="none" stroke="${look.top.shade}" stroke-width="1.8"/>'
    '<path d="M-5 -64.5Q3 -61.5 10 -64L10.5 -59.5Q3 -56.5 -6 -60Z" fill="$_paper" stroke-width="1.8"/>'
    // 노트북으로 뻗은 팔
    '${_limb('M4 -54L2 -42Q-4 -42 -21 -51', look.top.color, 6.5)}${_hand(-25, -53)}'
    // 얼굴
    '<path d="M-12.5 -84L-15.5 -77.5L-12.5 -76Q-12 -66 -2 -65.5Q12 -66 13 -82Q12 -96 0 -96Q-11 -95 -12.5 -84Z" fill="$_skin"/>'
    '${look.gender == Gender.female ? _sideHairLong : _sideHair}'
    '<path d="M0 -97Q8 -97 12 -91" fill="none" stroke="$_hairLight" stroke-width="2"/>'
    '<path d="M2.5 -79Q7.5 -81.5 8 -77Q7.5 -72.5 3.5 -73.5" fill="$_skin" stroke-width="1.8"/>'
    '<circle cx="-8" cy="-79" r="1.9" fill="$_line" stroke="none"/>'
    '<circle cx="-4.5" cy="-73.5" r="2.5" fill="$_blush" fill-opacity=".7" stroke="none"/>'
    '${look.gender == Gender.female ? _sideLash : ''}'
    '<path d="M-10.5 -71.5Q-8.5 -69.8 -6.5 -71" fill="none" stroke-width="1.8"/>';

String _leaving(PersonLook look) =>
    '$_shadow${_standingLegs(look)}'
    '${_limb('M-14 -56Q-20 -48 -19 -37', look.top.color, 6.5)}${_hand(-19, -33)}'
    '<path d="M-4.5 -70H4.5V-60H-4.5Z" fill="$_skinShade" stroke-width="2"/>'
    '<path d="M-11 -62.5Q-17.5 -60 -17 -50L-14.5 -34Q0 -30 14.5 -34L17 -50Q17.5 -60 11 -62.5Q0 -66 -11 -62.5Z" fill="${look.top.color}"/>'
    // 흔드는 팔
    '${_limb('M14 -57Q24 -54 25 -60L26 -70', look.top.color, 6.5)}${_hand(26.5, -75)}'
    '<path d="M33 -82Q36 -78 35 -73M20 -84Q18 -80 19 -76" fill="none" stroke-width="1.8"/>'
    // 배낭
    '<path d="M-4 -60.5Q-4 -64 0 -64Q4 -64 4 -60.5" fill="none" stroke-width="1.8"/>'
    '<path d="M-12 -52Q-12 -61.5 0 -61.5Q12 -61.5 12 -52V-38Q12 -33 7 -33H-7Q-12 -33 -12 -38Z" fill="$_purple"/>'
    '<path d="M-12 -51Q0 -45 12 -51" fill="none" stroke-width="1.8"/>'
    '<rect x="-7.5" y="-44" width="15" height="8" rx="2.5" fill="$_purpleLight" stroke-width="1.8"/>'
    // 뒷머리
    '${look.gender == Gender.male ? _ears : ''}'
    '${look.gender == Gender.female ? _backHairLong : _backHair}'
    '<path d="M-9 -92Q-5 -97 2 -96.5" fill="none" stroke="$_hairLight" stroke-width="2"/>'
    '<path d="M2 -88Q-1 -84 1 -80" fill="none" stroke="$_hairLight" stroke-width="1.8"/>';
