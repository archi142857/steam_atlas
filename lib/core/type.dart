import 'package:flutter/painting.dart';

/// 글자 스타일. 확정안의 글꼴 두 벌을 크기와 줄 높이(px)로 부른다.
///
/// - [name] — Hahmlet. 표제어, 기관차 이름, 뜻풀이, 화면과 절 제목.
/// - [text] — Noto Sans KR. 나머지 모두. 숫자가 줄을 맞춰야 하면 `tabular`.
///
/// 줄 높이는 CSS 처럼 글자 위아래로 똑같이 나눈다([TextLeadingDistribution.even]).
/// Hahmlet 에 없는 한자('첸진(前進)')는 Noto Sans KR 로 이어 그린다.
class AtlasType {
  const AtlasType._();

  static const serif = 'Hahmlet';
  static const sans = 'Noto Sans KR';

  static const tabularFigures = [FontFeature.tabularFigures()];

  static TextStyle name(
    double size,
    double line, {
    FontWeight weight = FontWeight.w600,
    Color? color,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontFamily: serif,
        fontFamilyFallback: const [sans],
        fontSize: size,
        height: line / size,
        leadingDistribution: TextLeadingDistribution.even,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing ?? 0,
      );

  static TextStyle text(
    double size,
    double line, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    bool tabular = false,
  }) =>
      TextStyle(
        fontFamily: sans,
        fontSize: size,
        height: line / size,
        leadingDistribution: TextLeadingDistribution.even,
        fontWeight: weight,
        color: color,
        letterSpacing: 0,
        fontFeatures: tabular ? tabularFigures : null,
      );
}
