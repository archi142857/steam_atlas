import 'package:flutter/material.dart';

import 'type.dart';

/// 확정안(S 화면)의 색. 화면 코드는 색을 직접 쓰지 않고 `context.colors` 로 여기서 가져온다.
///
/// - 놋쇠([brass])는 입력 커서, 색인의 현재 위치, 목록의 자모 머리, 출처 번호에만 쓴다.
/// - 표와 절의 시작은 [rule] 1px, 줄 사이는 [hairline] 1px. 그림자·그라디언트·카드는 쓰지 않는다.
/// - 고른 줄·칸·버튼은 [ink] 바탕에 [onInk] 글자로 뒤집는다.
@immutable
class AtlasColors extends ThemeExtension<AtlasColors> {
  const AtlasColors({
    required this.bg,
    required this.ink,
    required this.sub,
    required this.faint,
    required this.rule,
    required this.hairline,
    required this.field,
    required this.brass,
    required this.chipEdge,
    required this.edge,
    required this.ghost,
    required this.track,
    required this.onInk,
    required this.onInkSub,
    required this.clear,
    required this.sea,
    required this.land,
    required this.coast,
  });

  /// 바탕 / 글자 / 보조 글자 / 흐린 글자.
  final Color bg;
  final Color ink;
  final Color sub;
  final Color faint;

  /// 표·절의 시작 선(밝게에서는 글자색) / 줄 사이 가는 선.
  final Color rule;
  final Color hairline;

  /// 입력칸 바탕.
  final Color field;
  final Color brass;

  /// 고르는 칸(필터·언어)의 테두리 / 작은 버튼의 테두리와 고르지 않은 라디오.
  final Color chipEdge;
  final Color edge;

  /// 항목이 없는 색인 글자, 시트 손잡이.
  final Color ghost;

  /// 꺼진 스위치.
  final Color track;

  /// 뒤집힌 줄·칸·버튼 위의 글자와 보조 글자.
  final Color onInk;
  final Color onInkSub;

  /// 검색창 '지우기' 단추의 원.
  final Color clear;

  /// 지도의 바다 / 육지 / 해안선과 국경.
  final Color sea;
  final Color land;
  final Color coast;

  static const light = AtlasColors(
    bg: Color(0xFFFFFFFF),
    ink: Color(0xFF1A1C1B),
    sub: Color(0xFF4A4F4C),
    faint: Color(0xFF6B716D),
    rule: Color(0xFF1A1C1B),
    hairline: Color(0xFFE4E6E3),
    field: Color(0xFFF1F2F0),
    brass: Color(0xFF8A6416),
    chipEdge: Color(0xFFC3C9C5),
    edge: Color(0xFF9AA09C),
    ghost: Color(0xFFC4C9C5),
    track: Color(0xFFD3D7D4),
    onInk: Color(0xFFFFFFFF),
    onInkSub: Color(0xFFBFC4C0),
    clear: Color(0xFF9AA09C),
    sea: Color(0xFFEDF0EE),
    land: Color(0xFFFFFFFF),
    coast: Color(0xFFC3C9C5),
  );

  static const dark = AtlasColors(
    bg: Color(0xFF151817),
    ink: Color(0xFFE7EAE7),
    sub: Color(0xFFB7BDB9),
    faint: Color(0xFF8F9692),
    rule: Color(0xFF9AA19C),
    hairline: Color(0xFF2D322F),
    field: Color(0xFF232725),
    brass: Color(0xFFC9A35B),
    chipEdge: Color(0xFF474D4A),
    edge: Color(0xFF5C625E),
    ghost: Color(0xFF474D4A),
    track: Color(0xFF474D4A),
    onInk: Color(0xFF151817),
    onInkSub: Color(0xFF4A4F4C),
    clear: Color(0xFF5C625E),
    sea: Color(0xFF151817),
    land: Color(0xFF2D322F),
    coast: Color(0xFF474D4A),
  );

  @override
  AtlasColors copyWith() => this;

  @override
  AtlasColors lerp(covariant AtlasColors? other, double t) {
    if (other == null) return this;
    Color m(Color a, Color b) => Color.lerp(a, b, t)!;
    return AtlasColors(
      bg: m(bg, other.bg),
      ink: m(ink, other.ink),
      sub: m(sub, other.sub),
      faint: m(faint, other.faint),
      rule: m(rule, other.rule),
      hairline: m(hairline, other.hairline),
      field: m(field, other.field),
      brass: m(brass, other.brass),
      chipEdge: m(chipEdge, other.chipEdge),
      edge: m(edge, other.edge),
      ghost: m(ghost, other.ghost),
      track: m(track, other.track),
      onInk: m(onInk, other.onInk),
      onInkSub: m(onInkSub, other.onInkSub),
      clear: m(clear, other.clear),
      sea: m(sea, other.sea),
      land: m(land, other.land),
      coast: m(coast, other.coast),
    );
  }
}

extension AtlasColorsContext on BuildContext {
  AtlasColors get colors => Theme.of(this).extension<AtlasColors>()!;
}

class AppTheme {
  const AppTheme._();

  /// 음영 삽화와 차륜 도식을 얹는 판. 어둡게에서도 흰색이다 — 검정·진녹 도색이 어두운 바탕에 묻히지 않게.
  static const plate = Color(0xFFFFFFFF);

  /// 판 위에 긋는 도식의 기본 선 색(도색이 없을 때). 판이 늘 흰색이라 테마와 무관하다.
  static const plateInk = Color(0xFF1A1C1B);

  /// 뒤 화면을 덮는 막 — 필터 시트 / 첫 실행 언어 창.
  static const sheetScrim = Color(0x731A1C1B);
  static const dialogScrim = Color(0x661A1C1B);

  static ThemeData light() => _base(AtlasColors.light, Brightness.light);
  static ThemeData dark() => _base(AtlasColors.dark, Brightness.dark);

  static ThemeData _base(AtlasColors c, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.ink,
      onPrimary: c.onInk,
      secondary: c.sub,
      onSecondary: c.bg,
      error: c.ink,
      onError: c.onInk,
      surface: c.bg,
      onSurface: c.ink,
      onSurfaceVariant: c.faint,
      surfaceContainerLowest: c.bg,
      surfaceContainerLow: c.bg,
      surfaceContainer: c.bg,
      surfaceContainerHigh: c.bg,
      surfaceContainerHighest: c.field,
      surfaceTint: Colors.transparent,
      outline: c.edge,
      outlineVariant: c.hairline,
      inverseSurface: c.ink,
      onInverseSurface: c.onInk,
      inversePrimary: c.onInk,
      shadow: Colors.transparent,
      scrim: sheetScrim,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: [c],
      fontFamily: AtlasType.sans,
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      // 누른 자리는 물결 없이 옅게만 표시한다
      splashFactory: NoSplash.splashFactory,
      highlightColor: c.ink.withValues(alpha: 0.06),
      hoverColor: c.ink.withValues(alpha: 0.03),
      dividerTheme: DividerThemeData(color: c.hairline, space: 1, thickness: 1),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.brass,
        selectionHandleColor: c.brass,
        selectionColor: c.brass.withValues(alpha: 0.28),
      ),
      // 라이선스 화면(showLicensePage)이 쓴다
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AtlasType.name(22, 30, weight: FontWeight.w700, color: c.ink),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.ink,
        contentTextStyle: AtlasType.text(14, 20, color: c.onInk),
        actionTextColor: c.onInk,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
