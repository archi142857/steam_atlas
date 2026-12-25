import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:steam_atlas/l10n/strings.dart';
import 'package:steam_atlas/models/locomotive.dart';

import 'support/data.dart';

/// 앱에 넣은 글꼴에 화면에 나오는 글자가 다 있는지.
///
/// 글꼴은 한자를 데이터에 나오는 것만 남기고 줄였다. 새 한자가 들어와 이 시험이 실패하면
/// `tools/build_fonts.py` 로 글꼴을 다시 만든다. 원본 글꼴에도 없는 글자면 [_fromPhone] 에 더한다.
void main() {
  final sans = _characters('assets/fonts/NotoSansKR.ttf');
  final serif = _characters('assets/fonts/Hahmlet.ttf');

  test('데이터와 문구의 글자가 본문 글꼴에 있다', () {
    final used = <int>{};
    void walk(Object? o, [String key = '']) {
      // 화면에 나오지 않는 칸: 링크, 지도 앱에 넘기는 검색어, 국기 이모지
      if (const {'url', 'query', 'flag'}.contains(key)) return;
      if (o is String) used.addAll(o.runes);
      if (o is Map) o.forEach((k, v) => walk(v, '$k'));
      if (o is List) o.forEach(walk);
    }

    for (final path in const [
      'assets/data/locomotives.json',
      'assets/data/countries.json',
      'assets/illustrations/index.json',
    ]) {
      walk(jsonDecode(File(path).readAsStringSync()));
    }
    for (final m in Msg.values) {
      used
        ..addAll(m.ko.runes)
        ..addAll(m.en.runes);
    }

    final missing = used.where((c) => c > 0x20 && !sans.contains(c)).map(String.fromCharCode).toSet();
    expect(missing.difference(_fromPhone), isEmpty);
  });

  test('이름과 뜻풀이의 한글과 라틴 글자가 이름 글꼴에 있다', () {
    // 한자와 일본 글자는 Hahmlet 에 없어 본문 글꼴로 이어 그린다
    final data = loadDataset();
    final used = {
      for (final l in data.locomotives)
        for (final lang in Lang.values) ...[...l.nameOf(lang).runes, ...l.gloss.of(lang).runes],
      for (final m in Msg.values) ...[...m.ko.runes, ...m.en.runes],
    };
    final missing = used.where((c) => c > 0x20 && (c < 0x3000 || c >= 0xAC00) && !serif.contains(c));
    expect(missing.map(String.fromCharCode), isEmpty);
  });
}

/// Noto Sans KR 원본에 없어 전화기에 있는 글꼴로 그리는 글자. 폴란드와 체코 글자, 분수, 외국 책과 자료 제목의 간체자와 일본 한자.
final _fromPhone = {
  for (final c in 'ąęŁłśżŽ⅛⅜⅝⅞专両严么伟传你内历吗啦喷头实岁庁报济満状现种称纪线编胶脱证调载过这进铁雾馆髙鸣'.runes) String.fromCharCode(c),
};

/// 글꼴 파일의 글자 표(cmap)를 읽는다.
Set<int> _characters(String path) {
  final d = ByteData.sublistView(File(path).readAsBytesSync());
  int? cmap;
  for (var i = 0, at = 12; i < d.getUint16(4); i++, at += 16) {
    if (d.getUint32(at) == 0x636D6170) cmap = d.getUint32(at + 8); // 'cmap'
  }
  final chars = <int>{};
  for (var i = 0; i < d.getUint16(cmap! + 2); i++) {
    final at = cmap + d.getUint32(cmap + 4 + i * 8 + 4);
    switch (d.getUint16(at)) {
      case 4:
        final segments = d.getUint16(at + 6) ~/ 2;
        final ends = at + 14, starts = ends + segments * 2 + 2;
        final deltas = starts + segments * 2, offsets = deltas + segments * 2;
        for (var s = 0; s < segments; s++) {
          final start = d.getUint16(starts + s * 2), end = d.getUint16(ends + s * 2);
          final offset = d.getUint16(offsets + s * 2);
          for (var c = start; c <= end && c != 0xFFFF; c++) {
            final glyph = offset == 0
                ? (c + d.getUint16(deltas + s * 2)) & 0xFFFF
                : d.getUint16(offsets + s * 2 + offset + (c - start) * 2);
            if (glyph != 0) chars.add(c);
          }
        }
      case 12:
        for (var g = 0; g < d.getUint32(at + 12); g++) {
          final group = at + 16 + g * 12;
          for (var c = d.getUint32(group); c <= d.getUint32(group + 4); c++) {
            chars.add(c);
          }
        }
    }
  }
  return chars;
}
