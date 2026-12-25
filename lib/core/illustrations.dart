import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../models/locomotive.dart';

/// 기관차 삽화 — 목록(`assets/illustrations/index.json`)을 읽는다.
///
/// 판본은 조립 당시 · 운행 당시 · 보존 모습 셋이고, 기관차마다 자료로 찾을 수 있는 것만 있다.
/// 고른 판본이 없으면 목록의 `fallback` 순서로 있는 것을 쓴다. 목록에 없는 기관차는 차륜 도식을 그린다.
/// 새 삽화가 오면 SVG 와 목록만 바꾸면 된다(코드는 그대로).
enum IllustrationPhase {
  built,
  service,
  preserved;

  static IllustrationPhase? parse(String? raw) {
    for (final p in values) {
      if (p.name == raw) return p;
    }
    return null;
  }
}

/// 그림 스타일. 상세·비교는 음영, 목록·연표는 실루엣.
enum IllustrationStyle {
  shaded,
  silhouette;

  /// 앱에 넣은 크기. 판본마다 음영 기본·`.m` 과 실루엣 `.s` 셋만 넣었다(디자인 `삽화\README.md`).
  Set<String> get shippedSizes => switch (this) {
        IllustrationStyle.shaded => const {'', '.m'},
        IllustrationStyle.silhouette => const {'.s'},
      };
}

/// 판본 하나 — 파일 이름의 `variant`(없음 또는 `.service`)와 그 판본의 때(`phase`), 그림 설명.
///
/// 파일 이름의 `.service` 는 옛 이름이라 보존 모습인 것도 있다. 판본은 반드시 [phase] 로 찾는다.
class IllustrationVariant {
  const IllustrationVariant({
    required this.variant,
    required this.phase,
    required this.captionKo,
    required this.captionEn,
  });

  final String variant;
  final IllustrationPhase phase;
  final String captionKo;
  final String captionEn;

  String caption(Lang lang) => lang == Lang.en && captionEn.isNotEmpty ? captionEn : captionKo;
}

/// 한 기관차의 삽화 묶음.
class IllustrationSet {
  const IllustrationSet({required this.id, required this.variants, this.provisional = false});

  final String id;
  final List<IllustrationVariant> variants;

  /// 근거가 틀렸거나 모자라 다시 그릴 그림(`status: provisional`). 항목 화면의 그림 설명 아래에 임시 그림이라고 적는다.
  final bool provisional;
}

class IllustrationIndex {
  const IllustrationIndex({
    this.sizes = const [('', 280), ('.m', 150), ('.s', 0)],
    this.fallback = const {},
    this.phaseLabels = const {},
    this.defaultPhase = IllustrationPhase.built,
    this.sets = const {},
  });

  static const empty = IllustrationIndex();
  static const assetDir = 'assets/illustrations';
  static const indexAsset = '$assetDir/index.json';

  /// 크기 접미사와 그 크기를 쓰기 시작하는 폭(논리 px). 큰 것부터.
  final List<(String, double)> sizes;
  final Map<IllustrationPhase, List<IllustrationPhase>> fallback;
  final Map<IllustrationPhase, (String, String)> phaseLabels;
  final IllustrationPhase defaultPhase;
  final Map<String, IllustrationSet> sets;

  factory IllustrationIndex.fromJson(Map<String, dynamic> j) {
    final sizes = <(String, double)>[
      for (final s in (j['sizes'] as List? ?? const []))
        ((s as Map)['suffix'] as String? ?? '', ((s['minWidth'] as num?) ?? 0).toDouble()),
    ]..sort((a, b) => b.$2.compareTo(a.$2));

    final fallback = <IllustrationPhase, List<IllustrationPhase>>{};
    for (final e in ((j['fallback'] as Map?) ?? const {}).entries) {
      final key = IllustrationPhase.parse(e.key as String?);
      if (key == null) continue;
      fallback[key] = (e.value as List? ?? const [])
          .map((p) => IllustrationPhase.parse(p as String?))
          .whereType<IllustrationPhase>()
          .toList();
    }

    final labels = <IllustrationPhase, (String, String)>{};
    for (final e in ((j['phases'] as Map?) ?? const {}).entries) {
      final key = IllustrationPhase.parse(e.key as String?);
      if (key == null) continue;
      final m = e.value as Map;
      labels[key] = ((m['ko'] as String?) ?? key.name, (m['en'] as String?) ?? key.name);
    }

    final sets = <String, IllustrationSet>{};
    for (final raw in (j['locomotives'] as List? ?? const [])) {
      final m = raw as Map<String, dynamic>;
      final id = m['id'] as String;
      final variants = <IllustrationVariant>[
        for (final v in (m['variants'] as List? ?? const []))
          if (IllustrationPhase.parse((v as Map)['phase'] as String?) case final phase?)
            IllustrationVariant(
              variant: v['variant'] as String? ?? '',
              phase: phase,
              captionKo: ((v['caption'] as Map?)?['ko'] as String?) ?? '',
              captionEn: ((v['caption'] as Map?)?['en'] as String?) ?? '',
            ),
      ];
      if (variants.isEmpty) continue;
      sets[id] = IllustrationSet(id: id, variants: variants, provisional: m['status'] == 'provisional');
    }

    return IllustrationIndex(
      sizes: sizes.isEmpty ? const [('', 280), ('.m', 150), ('.s', 0)] : sizes,
      fallback: fallback,
      phaseLabels: labels,
      defaultPhase: IllustrationPhase.parse(j['defaultPhase'] as String?) ?? IllustrationPhase.built,
      sets: sets,
    );
  }

  static Future<IllustrationIndex> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(indexAsset);
    return IllustrationIndex.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  bool has(String id) => sets.containsKey(id);

  bool isProvisional(String id) => sets[id]?.provisional ?? false;

  /// 설정 칸 이름(조립 당시 · 운행 당시 · 보존 모습). 목록에 없으면 기본 이름.
  String phaseLabel(IllustrationPhase p, Lang lang) {
    final l = phaseLabels[p];
    if (l != null) return lang == Lang.en ? l.$2 : l.$1;
    return switch (p) {
      IllustrationPhase.built => lang == Lang.en ? 'As built' : '조립 당시',
      IllustrationPhase.service => lang == Lang.en ? 'In service' : '운행 당시',
      IllustrationPhase.preserved => lang == Lang.en ? 'As preserved' : '보존 모습',
    };
  }

  /// [want] 판본을 고른다. 없으면 `fallback` 순서로 있는 것. 삽화가 없는 기관차면 null.
  IllustrationVariant? pick(String id, IllustrationPhase want) {
    final set = sets[id];
    if (set == null) return null;
    final order = fallback[want] ?? [want, ...IllustrationPhase.values.where((p) => p != want)];
    for (final p in order) {
      for (final v in set.variants) {
        if (v.phase == p) return v;
      }
    }
    return set.variants.first;
  }

  /// 그려지는 폭 [widthPx](논리 px)에 맞는 크기 접미사. 그 스타일로 넣은 크기 가운데서 고른다.
  /// 기준 폭보다 좁으면 넣은 것 중 가장 작은 판(음영은 `.m`).
  String sizeFor(IllustrationStyle style, double widthPx) {
    final shipped = style.shippedSizes;
    for (final (suffix, minWidth) in sizes) {
      if (widthPx >= minWidth && shipped.contains(suffix)) return suffix;
    }
    for (final (suffix, _) in sizes.reversed) {
      if (shipped.contains(suffix)) return suffix;
    }
    return shipped.first;
  }

  /// `<id>.<style><variant><size>.svg`
  static String assetPath(String id, IllustrationStyle style, IllustrationVariant v, String size) =>
      '$assetDir/$id.${style.name}${v.variant}$size.svg';
}

/// 읽어 둔 SVG 와 그 viewBox. viewBox 단위는 mm 다(x 는 맨 앞 차축이 0, y 는 레일 윗면이 0, 위가 음수).
class IllustrationSvg {
  const IllustrationSvg(this.svg, this.minY, this.width, this.height);

  final String svg;

  /// viewBox 의 위쪽 끝(mm, 레일 윗면 위는 음수)과 폭·높이(mm).
  final double minY;
  final double width;
  final double height;

  double get aspect => height == 0 ? 1 : width / height;

  /// 레일 윗면 위로 그림이 차지하는 높이와 아래로 남는 높이(mm). 두 량을 레일에 맞춰 놓을 때 쓴다.
  double get aboveRail => -minY;
  double get belowRail => minY + height;

  static final _cache = <String, Future<IllustrationSvg?>>{};
  static final _done = <String, IllustrationSvg?>{};

  /// 이미 읽어 둔 것. 없거나 아직 읽는 중이면 null — 화면이 한 프레임 비어 보이지 않게 먼저 본다.
  static IllustrationSvg? peek(String path) => _done[path];

  /// 한 번 읽은 파일은 기억해 둔다. 파일이 없거나 viewBox 를 못 읽으면 null(→ 차륜 도식).
  static Future<IllustrationSvg?> load(String path, {AssetBundle? bundle}) =>
      _cache.putIfAbsent(path, () async {
        IllustrationSvg? out;
        try {
          final s = await (bundle ?? rootBundle).loadString(path, cache: false);
          final m = RegExp(r'viewBox="\s*([-\d.]+)[\s,]+([-\d.]+)[\s,]+([\d.]+)[\s,]+([\d.]+)\s*"').firstMatch(s);
          if (m != null) {
            out = IllustrationSvg(s, double.parse(m.group(2)!), double.parse(m.group(3)!), double.parse(m.group(4)!));
          }
        } catch (_) {
          out = null;
        }
        _done[path] = out;
        return out;
      });
}
