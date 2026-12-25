import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:steam_atlas/core/illustrations.dart';

/// 삽화 목록(`assets/illustrations/index.json`, 디자인의 `삽화-목록.json`)과 SVG 가 서로 맞는지.
/// 새 삽화가 오면 SVG 와 목록만 바꾸므로, 빠진 파일·없는 id·잘못된 판본을 여기서 잡는다.
void main() {
  final index = IllustrationIndex.fromJson(
      jsonDecode(File(IllustrationIndex.indexAsset).readAsStringSync()) as Map<String, dynamic>);
  final data = jsonDecode(File('assets/data/locomotives.json').readAsStringSync()) as Map<String, dynamic>;
  final ids = {for (final l in data['locomotives'] as List) (l as Map)['id'] as String};

  test('목록의 기관차는 모두 앱 데이터에 있다', () {
    expect(index.sets, isNotEmpty);
    for (final id in index.sets.keys) {
      expect(ids, contains(id), reason: id);
    }
  });

  test('판본마다 앱에 넣을 세 파일(음영 기본·.m, 실루엣 .s)이 있고 viewBox 가 있다', () {
    for (final set in index.sets.values) {
      for (final v in set.variants) {
        for (final (style, size) in [
          (IllustrationStyle.shaded, ''),
          (IllustrationStyle.shaded, '.m'),
          (IllustrationStyle.silhouette, '.s'),
        ]) {
          final path = IllustrationIndex.assetPath(set.id, style, v, size);
          final f = File(path);
          expect(f.existsSync(), isTrue, reason: path);
          final s = f.readAsStringSync();
          expect(RegExp(r'viewBox="[-\d. ]+"').hasMatch(s), isTrue, reason: '$path viewBox');
          // flutter_svg 범위: 필터·클립·마스크·글자·이미지·패턴을 쓰지 않는다(디자인 README)
          for (final tag in ['<filter', '<clipPath', '<mask', '<text', '<image', '<pattern', '<use']) {
            expect(s.contains(tag), isFalse, reason: '$path $tag');
          }
        }
      }
    }
  });

  test('판본은 한 기관차 안에서 겹치지 않고, 그림 설명이 한영으로 있다', () {
    for (final set in index.sets.values) {
      final phases = set.variants.map((v) => v.phase).toList();
      expect(phases.toSet().length, phases.length, reason: set.id);
      for (final v in set.variants) {
        expect(v.captionKo, isNotEmpty, reason: '${set.id}${v.variant}');
        expect(v.captionEn, isNotEmpty, reason: '${set.id}${v.variant}');
      }
    }
  });

  test('고른 판본이 없으면 fallback 순서로 — 모가형 보존 모습 → 운행 당시', () {
    expect(index.defaultPhase, IllustrationPhase.built);
    expect(index.pick('kr-moga', IllustrationPhase.preserved)?.phase, IllustrationPhase.service);
    expect(index.pick('kr-teou', IllustrationPhase.preserved)?.phase, IllustrationPhase.built);
    // 파일 이름이 .service 여도 보존 모습인 판본이 있다 — 판본은 phase 로 찾는다
    expect(index.pick('kr-pashi5', IllustrationPhase.preserved)?.variant, '.service');
    expect(index.pick('xx-none', IllustrationPhase.built), isNull);
    for (final set in index.sets.values) {
      for (final p in IllustrationPhase.values) {
        expect(index.pick(set.id, p), isNotNull, reason: '${set.id} $p');
      }
    }
  });

  test('크기는 그려지는 폭으로: 280 이상 기본, 그 아래 음영은 .m, 실루엣은 늘 .s', () {
    expect(index.sizeFor(IllustrationStyle.shaded, 320), '');
    expect(index.sizeFor(IllustrationStyle.shaded, 280), '');
    expect(index.sizeFor(IllustrationStyle.shaded, 200), '.m');
    expect(index.sizeFor(IllustrationStyle.shaded, 120), '.m');
    expect(index.sizeFor(IllustrationStyle.silhouette, 100), '.s');
    expect(index.sizeFor(IllustrationStyle.silhouette, 400), '.s');
  });

  test('판본 칸 이름(조립 당시·운행 당시·보존 모습)이 목록에 다 있다', () {
    for (final p in IllustrationPhase.values) {
      expect(index.phaseLabels[p], isNotNull, reason: '$p');
    }
  });
}
