import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:steam_atlas/core/licenses.dart';
import 'package:steam_atlas/l10n/strings.dart';
import 'package:steam_atlas/models/locomotive.dart';

import 'support/data.dart';

void main() {
  test('문구마다 한국어와 영어가 있고 영어에는 한글이 없다', () {
    for (final m in Msg.values) {
      expect(m.ko.trim(), isNotEmpty, reason: m.name);
      expect(m.en.trim(), isNotEmpty, reason: m.name);
      expect(hangul.hasMatch(m.en), isFalse, reason: '${m.name}: ${m.en}');
    }
  });

  test('안내문은 해요체로 끝나고, 긴 막대와 가운뎃점, 느낌표를 쓰지 않는다', () {
    for (final m in Msg.values) {
      if (m.ko.endsWith('.')) expect(m.ko, endsWith('요.'), reason: m.name);
      expect(m.ko.endsWith('.'), m.en.endsWith('.'), reason: '${m.name}: 마침표가 한쪽에만 있다');
      for (final s in [m.ko, m.en]) {
        expect(RegExp('[·–—!*]').hasMatch(s), isFalse, reason: '${m.name}: $s');
      }
    }
  });

  test('수가 들어가는 문구', () {
    const ko = Phrases(Lang.ko), en = Phrases(Lang.en);
    expect([ko.locomotives(13), en.locomotives(13), en.locomotives(1)],
        ['13량', '13 locomotives', '1 locomotive']);
    expect([ko.byYear(76), en.byYear(76)], ['76량, 제작 연도순', '76 locomotives, by year built']);
    expect([ko.places(68), en.places(68), en.places(1)], ['보존 위치 68곳', '68 locations', '1 location']);
    expect(
        [ko.collection(1200, 16), en.collection(1200, 1)], ['1,200량, 16개국', '1,200 locomotives, 1 country']);
    expect([ko.verified(71, 5), ko.verified(76, 0)], ['71량 확정, 5량 확인 중', '76량 확정']);
    expect([en.verified(71, 5), en.verified(76, 0)], ['71 confirmed, 5 in review', '76 confirmed']);
    expect([ko.filterButton(0), ko.filterButton(2), en.filterButton(2)], ['필터', '필터 2', 'Filter 2']);
    expect([ko.comparing(1), en.comparing(2)], ['비교 중 1/2', 'Comparing 2/2']);
  });

  test('기간은 한국어에서 물결표, 영어에서 붙임표로 잇는다', () {
    const ko = Phrases(Lang.ko), en = Phrases(Lang.en);
    final data = loadDataset();
    final first = data.eras.first, last = data.eras.last;
    expect([ko.eraRange(first, 4), en.eraRange(first, 1)], ['1804~1839, 4량', '1804-1839, 1 locomotive']);
    expect([ko.eraRange(last, 2), en.eraRange(last, 2)], ['1980~현재, 2량', '1980-present, 2 locomotives']);
    Locomotive byId(String id) => data.locomotives.firstWhere((l) => l.id == id);
    expect([ko.built(byId('jp-d51')), en.built(byId('jp-d51'))], ['1936~1945', '1936-1945']);
    expect(ko.built(byId('gb-lner-a4-mallard')), '1938');
  });

  test('궤간 이름은 표준궤 1,435 mm 를 기준으로 가르고, 표준궤보다 앞선 두 궤간에는 붙이지 않는다', () {
    const ko = Phrases(Lang.ko);
    expect([1067, 1435, 1524].map(ko.gaugeClass), ['협궤', '표준궤', '광궤']);
    expect([1321, 1422].map(ko.gaugeClass), [null, null]);
  });

  test('나라, 시대, 생김새, 도색 계열 이름이 영어로도 있다', () {
    const en = Phrases(Lang.en);
    final data = loadDataset();
    final names = [
      for (final c in data.countries) en.country(c),
      for (final e in data.eras) ...[en.era(e), en.eraNote(e)],
      for (final s in data.shapes) en.shape(s),
      for (final f in LiveryFamily.values) en.liveryFamily(f),
      for (final s in LocoStatus.values) s.label(Lang.en),
    ];
    for (final name in names) {
      expect(name, isNotEmpty);
      expect(hangul.hasMatch(name), isFalse, reason: name);
    }
  });

  test('설정에 보이는 버전이 pubspec 과 같다', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(r'^version:\s*([\d.]+)', multiLine: true).firstMatch(pubspec)!.group(1);
    expect(appVersion, version, reason: 'pubspec 의 판을 올리면 lib/core/licenses.dart 의 appVersion 도 고친다');
  });
}
