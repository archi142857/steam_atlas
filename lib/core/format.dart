/// 표시용 포맷 헬퍼.
class Fmt {
  const Fmt._();

  static final _hangul = RegExp('[\u1100-\u11FF\u3130-\u318F\uAC00-\uD7A3]');

  /// 한글 낱말 중간에서 줄이 바뀌지 않게 한다(CSS 의 `word-break: keep-all`).
  ///
  /// Flutter 는 한글을 글자 단위로 줄바꿈해서 '기관/차'처럼 낱말이 갈린다. 낱말 안의 글자 사이에
  /// 보이지 않는 WORD JOINER(U+2060)를 넣어 띄어쓰기에서만 줄이 바뀌게 한다. 화면 표시에만 쓴다.
  /// 한글이 없는 낱말은 그대로 둔다 — 영어 화면의 'narrow-gauge' 는 붙임표에서 줄을 바꿀 수 있어야 한다.
  static String keepAll(String s) => _hangul.hasMatch(s)
      ? s
          .split(' ')
          .map((w) => w.runes.length < 2 || !_hangul.hasMatch(w)
              ? w
              : w.runes.map(String.fromCharCode).join('\u2060'))
          .join(' ')
      : s;

  static String _thousands(num v) =>
      v.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

  /// 출처 값 그대로의 자릿수로 — 1067 → "1,067", 9.7 → "9.7", 145.17 → "145.17", 84.0 → "84".
  /// 제원표와 비교 화면이 같은 자릿수로 보인다(125.77 t 가 한쪽에서 125.8 t 가 되지 않게).
  static String plain(num v) {
    final whole = v is int || v == v.truncateToDouble();
    if (whole) return _thousands(v);
    final s = v.toString();
    final dot = s.indexOf('.');
    if (dot < 0 || s.contains('e')) return s;
    return '${_thousands(num.parse(s.substring(0, dot)))}${s.substring(dot)}';
  }
}
