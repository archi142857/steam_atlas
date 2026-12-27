import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/entry_kind.dart';
import '../core/format.dart';
import '../core/illustrations.dart';
import '../core/place_maps.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../data/locomotive_repository.dart';
import '../l10n/strings.dart';
import '../models/locomotive.dart';
import '../state/app_state.dart';
import '../widgets/atlas_icon.dart';
import '../widgets/common.dart';
import '../widgets/loco_illustration.dart';
import '../widgets/whyte_diagram.dart';
import 'compare_screen.dart';

/// 항목 화면 — 사전 한 장.
///
/// 순서: 그림 → 표제란(이름, 차륜 배치 / 제작, 수량, 보존 상태) → 뜻풀이 → 본문 → 제원 → 연혁
/// → 지금 있는 곳 → 출처 → 더 읽을거리.
///
/// 글은 자료조사 원고에서 온다. 문장·제원·연혁 끝의 작은 숫자는 아래 '출처' 목록의 번호다.
class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.locoId});

  final String locoId;

  static Future<void> push(BuildContext context, String id) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => DetailScreen(locoId: id)),
      );

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  @override
  void initState() {
    super.initState();
    final app = context.read<AppState>();
    scheduleMicrotask(() => app.addRecent(widget.locoId));
  }

  /// 비교 목록에 넣고 빼기. 두 량이 차면 알림에서 바로 비교 화면으로 갈 수 있다.
  void _toggleCompare(AppState app) {
    final wasFull = app.compareIds.length == 2;
    final added = app.toggleCompare(widget.locoId);
    if (!added) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      return;
    }
    if (app.compareIds.length < 2) {
      notify(context, Msg.oneMore.of(app.lang));
      return;
    }
    final navigator = Navigator.of(context); // 이 화면을 닫은 뒤에 눌러도 열리게 한다
    notify(
      context,
      (wasFull ? Msg.compareReplaced : Msg.compareAdded).of(app.lang),
      action: Msg.sideBySide.of(app.lang),
      onAction: () => CompareScreen.push(navigator.context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final repo = app.repo!;
    final lang = app.lang;
    final l = repo.byId(widget.locoId);
    if (l == null) {
      return Scaffold(
        body: SafeArea(
          child: WideBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [const PageHeader(), EmptyNote(context.t(Msg.entryNotFound))],
            ),
          ),
        ),
      );
    }

    final c = context.colors;
    final compared = app.isCompared(l.id);
    final saved = app.isFavorite(l.id);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WideBox(
              max: WideBox.picture,
              child: PageHeader(
                trailing: [
                  TextTap(
                    compared ? context.phrases.comparing(app.compareIds.length) : context.t(Msg.compare),
                    strong: compared,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    onTap: () => _toggleCompare(app),
                  ),
                  IconTap(
                    label: context.t(saved ? Msg.unsave : Msg.save),
                    onTap: () => app.toggleFavorite(l.id),
                    child: AtlasIcon(AtlasIcons.bookmark, filled: saved),
                  ),
                ],
              ),
            ),
            Expanded(
              child: InkArea(
                child: ListView(
                  padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
                  children: [
                    WideBox(max: WideBox.picture, child: _Figure(l)),
                    WideBox(child: _TitleBlock(l)),
                    WideBox(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Cited.sentences([(l.gloss.of(lang), l.gloss.src)],
                                style: AtlasType.name(18, 29, weight: FontWeight.w400, color: c.ink)),
                            if (l.body.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              _Cited.sentences([for (final s in l.body) (s.of(lang), s.src)],
                                  style: AtlasType.text(15, 26, color: c.sub)),
                            ],
                            if (!l.verified) ...[
                              const SizedBox(height: 10),
                              KeepText(context.t(Msg.inReview),
                                  style: AtlasType.text(13, 20, color: c.faint)),
                            ],
                            SectionTitle(context.t(Msg.specifications)),
                            _SpecTable(l, showOriginal: app.showOriginalUnits),
                            if (l.history.isNotEmpty) ...[
                              SectionTitle(context.t(Msg.history)),
                              RuledBox(
                                children: [
                                  for (final h in l.history)
                                    _FactRow(
                                      h.dateLabel(lang),
                                      vertical: 10,
                                      child: _Cited.sentences([(h.of(lang), h.src)],
                                          style: AtlasType.text(15, 22, color: c.ink)),
                                    ),
                                ],
                              ),
                            ],
                            SectionTitle(context.t(Msg.location)),
                            _Location(l),
                            if (l.sources.isNotEmpty) ...[
                              SectionTitle(context.t(Msg.sources)),
                              _Sources(l.sources),
                            ],
                            SectionTitle(context.t(Msg.furtherReading)),
                            _FurtherReading(l, repo),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 출처 번호가 붙은 글의 한 조각. [src] 는 이 조각 끝에 위첨자로 붙고, [gap] 은 앞 조각과의 사이(없으면 빈칸 하나)다.
class _Piece {
  const _Piece(this.text, this.style, {this.src = const [], this.gap});
  final String text;
  final TextStyle style;
  final List<int> src;
  final double? gap;
}

/// 출처 번호가 붙은 글. 화면 읽기 도구는 번호를 빼고 [label] 을 읽는다.
///
/// 번호만 다음 줄로 넘어가지 않게 마지막 낱말과 번호를 한 덩어리(줄 안의 작은 글)로 놓는다. 그 덩어리와 바깥 글의
/// 밑선이 어긋나지 않도록 줄의 뼈대([line])를 같게 하고, 글자 크기 설정도 여기서 한 번에 곱한다.
class _Cited extends StatelessWidget {
  const _Cited(this.pieces, {required this.line, required this.label});

  /// 문장들을 띄어 쓰며 잇는다.
  _Cited.sentences(List<(String, List<int>)> sentences, {required TextStyle style})
      : this(
          [for (final (text, src) in sentences) _Piece(text, style, src: src)],
          line: style,
          label: sentences.map((s) => s.$1).join(' '),
        );

  final List<_Piece> pieces;
  final TextStyle line;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    TextStyle sized(TextStyle s) => s.copyWith(fontSize: scaler.scale(s.fontSize!));
    final strut = StrutStyle.fromTextStyle(sized(line), forceStrutHeight: true);
    final number = sized(AtlasType.text(11, 13, tabular: true, color: context.colors.brass));

    return Text.rich(
      TextSpan(
        children: [
          for (final (i, p) in pieces.indexed) ...[
            if (i > 0)
              p.gap == null
                  ? TextSpan(text: ' ', style: sized(p.style))
                  : WidgetSpan(child: SizedBox(width: p.gap)),
            ..._piece(p.text, sized(p.style), p.src, strut, number),
          ],
        ],
      ),
      style: sized(line),
      strutStyle: strut,
      textScaler: TextScaler.noScaling,
      semanticsLabel: label,
    );
  }

  static List<InlineSpan> _piece(
      String text, TextStyle style, List<int> src, StrutStyle strut, TextStyle number) {
    if (src.isEmpty) return [TextSpan(text: Fmt.keepAll(text), style: style)];
    final cut = text.lastIndexOf(' ') + 1;
    return [
      if (cut > 0) TextSpan(text: Fmt.keepAll(text.substring(0, cut)), style: style),
      WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Text.rich(
          TextSpan(
            text: Fmt.keepAll(text.substring(cut)),
            children: [
              WidgetSpan(
                alignment: PlaceholderAlignment.aboveBaseline,
                baseline: TextBaseline.alphabetic,
                child: Padding(
                  padding: const EdgeInsets.only(left: 3, bottom: 3.5),
                  child: Text(([...src]..sort()).join(','), style: number, textScaler: TextScaler.noScaling),
                ),
              ),
            ],
          ),
          style: style,
          strutStyle: strut,
          textScaler: TextScaler.noScaling,
        ),
      ),
    ];
  }
}

/// 그림과 설명 한 줄. 삽화가 있으면 설정의 '기본 모습'에 맞는 판본, 없으면 차륜 도식.
/// 실물과 다른 것을 알고도 쓰는 임시 그림이면 설명 아래에 그렇다고 한 줄 더 적는다.
///
/// 어둡게에서는 흰 판 위에 놓는다 — 검정이나 진녹 도색이 바탕에 묻히지 않게.
class _Figure extends StatelessWidget {
  const _Figure(this.l);
  final Locomotive l;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final app = context.read<AppState>();
    final variant = context.select<AppState, IllustrationVariant?>((a) => a.illustrationFor(l.id));
    final dark = Theme.of(context).brightness == Brightness.dark;

    final caption = variant?.caption(context.lang) ??
        [
          context.t(Msg.diagramCaption),
          if (l.tenderAxles == null && l.effectiveTenderAxles > 0) context.t(Msg.tenderEstimated),
        ].join(', ');
    final picture = variant != null
        ? ShadedIllustration(id: l.id, variant: variant, semanticsLabel: caption)
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SizedBox(
              height: 84,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: WhyteDiagram(
                  wheel: l.wheel,
                  tenderAxles: l.effectiveTenderAxles,
                  height: 84,
                  livery: app.liveryOf(l),
                  shape: app.shapeOf(l),
                ),
              ),
            ),
          );
    final style = AtlasType.text(12, 17, color: c.faint);
    final note = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KeepText(caption, style: style),
        if (app.illustrations.isProvisional(l.id)) KeepText(context.t(Msg.provisionalDrawing), style: style),
      ],
    );

    if (dark) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
              decoration: BoxDecoration(color: AppTheme.plate, borderRadius: BorderRadius.circular(8)),
              child: picture,
            ),
            Padding(padding: const EdgeInsets.fromLTRB(4, 8, 4, 0), child: note),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          picture,
          Container(
            margin: const EdgeInsets.fromLTRB(6, 6, 6, 0),
            padding: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
            child: note,
          ),
        ],
      ),
    );
  }
}

/// 표제란 — 1px 테두리 표. 첫 줄은 이름과 차륜 배치(2:1), 둘째 줄은 제작, 수량, 보존 상태(같은 폭 셋).
class _TitleBlock extends StatelessWidget {
  const _TitleBlock(this.l);
  final Locomotive l;

  // 칸 하나의 폭. 양쪽 여백 16 과 선 1 을 빼고 셋으로 나눈다. 칸 안의 여백은 양쪽 10 이고 이름표만 오른쪽이 4 다
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _table(context, (box.maxWidth - 34) / 3));

  Widget _table(BuildContext context, double third) {
    final c = context.colors;
    final lang = context.lang;
    final line = BorderSide(color: c.rule);
    final value = AtlasType.text(17, 26, weight: FontWeight.w500, tabular: true, color: c.ink);

    // 'Wheel arrangement' 처럼 칸보다 긴 이름은 낱말 사이에서 줄을 바꾸고, 그만큼 행이 높아진다.
    Widget cell(Msg label, Widget child, EdgeInsets padding) => Padding(
          padding: padding.copyWith(right: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FitText(context.t(label), width: third - 14, style: AtlasType.text(11, 14, color: c.faint)),
              Padding(padding: EdgeInsets.only(right: padding.right - 4), child: child),
            ],
          ),
        );

    Widget row(List<(int, Widget)> cells) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, (flex, child)) in cells.indexed)
                Expanded(
                  flex: flex,
                  child: i == 0
                      ? child
                      : DecoratedBox(decoration: BoxDecoration(border: Border(left: line)), child: child),
                ),
            ],
          ),
        );

    Widget fact(String? text) => text == null
        ? KeepText(context.t(Msg.noData), style: AtlasType.text(13, 26, color: c.faint))
        : FitText(
            text,
            width: third - 20,
            style: text.length > 10 ? value.copyWith(fontSize: 13, height: 20 / 13) : value,
          );

    const top = EdgeInsets.fromLTRB(10, 8, 10, 10);
    const bottom = EdgeInsets.fromLTRB(10, 6, 10, 8);
    final classLine = l.classLine(lang);
    final nickname = l.nicknameOf(lang);

    return Container(
      margin: EdgeInsets.fromLTRB(16, Theme.of(context).brightness == Brightness.dark ? 16 : 18, 16, 0),
      decoration: BoxDecoration(border: Border.fromBorderSide(line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row([
            (
              2,
              cell(
                l.isClassEntry ? Msg.classLabel : Msg.nameLabel,
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.end,
                        children: [
                          Semantics(
                            header: true,
                            child: FitText(
                              l.nameOf(lang),
                              width: third * 2 - 20,
                              style: AtlasType.name(30, 38,
                                  weight: FontWeight.w700, color: c.ink, letterSpacing: -0.4),
                            ),
                          ),
                          if (lang == Lang.ko && l.nameEn != l.nameKo)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(l.nameEn, style: AtlasType.text(14, 20, color: c.sub)),
                            ),
                        ],
                      ),
                      if (classLine != null) KeepText(classLine, style: AtlasType.text(13, 20, color: c.faint)),
                      if (nickname != null)
                        KeepText('${context.t(Msg.nickname)} $nickname',
                            style: AtlasType.text(13, 20, color: c.faint)),
                    ],
                  ),
                ),
                top,
              ),
            ),
            (
              1,
              cell(
                Msg.wheelArrangement,
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  // 가라트(4-8-2+2-8-4)처럼 긴 표기는 줄을 바꾸지 않고 칸 폭에 맞춰 줄인다
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l.wheel.whyte,
                      softWrap: false, // 줄여 넣을 때 칸 높이를 두 줄로 잡지 않게
                      style: AtlasType.text(24, 38, weight: FontWeight.w600, tabular: true, color: c.ink),
                    ),
                  ),
                ),
                top,
              ),
            ),
          ]),
          DecoratedBox(
            decoration: BoxDecoration(border: Border(top: line)),
            child: row([
              (1, cell(Msg.built, fact(context.phrases.built(l)), bottom)),
              (1, cell(l.countsClass ? Msg.classTotal : Msg.numberBuilt, fact(l.quantityLabel(lang)), bottom)),
              (1, cell(Msg.status, FitText(l.status.label(lang), width: third - 20, style: value), bottom)),
            ]),
          ),
        ],
      ),
    );
  }
}

/// 표의 한 줄 — 왼쪽 이름(96px)과 오른쪽 내용. 첫 줄의 글자 밑선을 맞춘다.
class _FactRow extends StatelessWidget {
  const _FactRow(this.label, {required this.child, this.vertical = 9});
  final String label;
  final Widget child;
  final double vertical;

  @override
  Widget build(BuildContext context) => LineBelow(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: vertical),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              SizedBox(
                width: 96,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: KeepText(label,
                      style: AtlasType.text(13, 18, tabular: true, color: context.colors.faint)),
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      );
}

/// 제원표 — 원고의 순서(궤간 → 바퀴 → 실린더 → 압력 → 축거 → 물 → 속도 → 견인력 → 출력 → 중량 → 전장).
///
/// 값은 미터법, 그 옆에 원래 단위(설정에서 끌 수 있다)와 출처 번호. 단서(기준·변형)는 아래 줄에.
/// 최고속도는 설계·허용 값, 속도 기록은 시험·운행 중에 낸 값이라 따로 적는다.
class _SpecTable extends StatelessWidget {
  const _SpecTable(this.l, {required this.showOriginal});
  final Locomotive l;
  final bool showOriginal;

  static const _labels = <String, (Msg, String)>{
    'gaugeMm': (Msg.gauge, 'mm'),
    'driverDiameterMm': (Msg.driverDiameter, 'mm'),
    'leadingWheelDiameterMm': (Msg.leadingWheelDiameter, 'mm'),
    'trailingWheelDiameterMm': (Msg.trailingWheelDiameter, 'mm'),
    'cylinderSize': (Msg.cylinderSize, 'mm'),
    'cylinders': (Msg.cylinders, ''),
    'boilerPressureBar': (Msg.boilerPressure, 'bar'),
    'wheelbaseMm': (Msg.wheelbase, 'mm'),
    'waterL': (Msg.waterCapacity, 'L'),
    'topSpeedKmh': (Msg.topSpeed, 'km/h'),
    'recordSpeedKmh': (Msg.recordSpeed, 'km/h'),
    'tractiveEffortKn': (Msg.tractiveEffort, 'kN'),
    'powerKw': (Msg.powerOutput, 'kW'),
    'weightT': (Msg.weight, 't'),
    'lengthMm': (Msg.length, 'mm'),
  };

  /// 칸 이름 → 표시할 값(숫자는 원고의 자릿수 그대로). 값이 없으면 null.
  String? _value(String key) {
    final s = l.specs;
    if (key == 'cylinderSize') return s.cylinderSize;
    final num? n = switch (key) {
      'gaugeMm' => l.gaugeMm,
      'driverDiameterMm' => s.driverDiameterMm,
      'leadingWheelDiameterMm' => s.leadingWheelDiameterMm,
      'trailingWheelDiameterMm' => s.trailingWheelDiameterMm,
      'cylinders' => s.cylinders,
      'boilerPressureBar' => s.boilerPressureBar,
      'wheelbaseMm' => s.wheelbaseMm,
      'waterL' => s.waterL,
      'topSpeedKmh' => s.topSpeedKmh,
      'recordSpeedKmh' => s.recordSpeedKmh,
      'tractiveEffortKn' => s.tractiveEffortKn,
      'powerKw' => s.powerKw,
      'weightT' => s.weightT,
      'lengthMm' => s.lengthMm,
      _ => null,
    };
    return n == null ? null : Fmt.plain(n);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    // 원고에 궤간 출처가 없는 항목도 궤간 줄은 둔다(출처 번호 없이)
    final notes = <String, SpecNote>{
      if (!l.specNotes.containsKey('gaugeMm')) 'gaugeMm': const SpecNote(),
      ...l.specNotes,
    };

    final rows = <Widget>[];
    for (final MapEntry(:key, value: note) in notes.entries) {
      final label = _labels[key];
      final value = _value(key);
      if (label == null || value == null) continue;
      final (name, unit) = label;
      final beside = [
        if (showOriginal && note.orig != null) note.orig!,
        if (key == 'gaugeMm')
          if (Phrases(lang).gaugeClass(l.gaugeMm) case final gauge?) gauge,
        if (key == 'weightT' && l.specs.weightBasis != null) l.specs.weightBasis!.label(lang),
      ];
      final below = note.note(lang) ?? '';

      rows.add(
        _FactRow(
          context.t(name),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Value(value, unit, beside: beside, src: note.src),
              if (below.isNotEmpty) KeepText(below, style: AtlasType.text(13, 20, color: c.faint)),
            ],
          ),
        ),
      );
    }

    final basis = l.specsBasis?.of(lang) ?? '';
    return RuledBox(
      children: [
        if (basis.isNotEmpty)
          _FactRow(context.t(Msg.basis), child: KeepText(basis, style: AtlasType.text(13, 22, color: c.ink))),
        if (rows.isEmpty)
          EmptyNote(context.t(Msg.noSpecs), padding: const EdgeInsets.symmetric(vertical: 12))
        else
          ...rows,
      ],
    );
  }
}

/// 제원 값 한 줄 — 큰 숫자와 단위, 그 옆에 원래 단위나 기준([beside]), 끝에 출처 번호.
class _Value extends StatelessWidget {
  const _Value(this.value, this.unit, {required this.beside, required this.src});
  final String value;
  final String unit;
  final List<String> beside;
  final List<int> src;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final large = AtlasType.text(17, 22, weight: FontWeight.w500, tabular: true, color: c.ink);
    final small = AtlasType.text(13, 22, tabular: true, color: c.ink);
    final afterUnit = beside.isEmpty ? src : const <int>[];
    return _Cited(
      [
        _Piece(value, large, src: unit.isEmpty ? afterUnit : const []),
        if (unit.isNotEmpty) _Piece(unit, small, src: afterUnit),
        for (final (i, b) in beside.indexed)
          _Piece(b, small.copyWith(color: c.faint), gap: 10, src: i == beside.length - 1 ? src : const []),
      ],
      line: large,
      label: [if (unit.isEmpty) value else '$value $unit', ...beside].join(', '),
    );
  }
}

/// 지금 있는 곳 — 장소, 단서, 지도 앱 버튼. 좌표가 없는 곳('러시아 각지')은 글로만.
class _Location extends StatelessWidget {
  const _Location(this.l);
  final Locomotive l;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final loc = l.location;
    if (loc == null) {
      return RuledBox(
        children: [
          EmptyNote(
            context.t(l.status == LocoStatus.scrapped ? Msg.noneSurvive : Msg.noLocation),
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ],
      );
    }
    final note = loc.noteOf(lang) ?? '';
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Cited.sentences([(loc.nameOf(lang), loc.src)], style: AtlasType.text(15, 22, color: c.ink)),
        if (note.isNotEmpty) KeepText(note, style: AtlasType.text(13, 20, color: c.faint)),
      ],
    );
    // 누르면 지도 앱 선택창이 뜨고, 길게 누르면 좌표를 복사한다
    final button = !loc.hasPoint
        ? null
        : OutlineTap(
            context.t(Msg.openInMaps),
            onTap: () => PlaceMaps.open(context, l),
            onLongPress: () => PlaceMaps.copyCoordinates(context, l),
          );
    // 글자를 크게 쓰면 버튼을 아래로 내린다
    final large = MediaQuery.textScalerOf(context).scale(13) > 17;
    return RuledBox(
      children: [LineBelow(child: NoteRow(button: button, below: large, child: text))],
    );
  }
}

/// 출처 목록. 원문 링크가 있는 줄은 서지에 가는 밑줄을 긋고, 줄 어디를 눌러도 링크를 연다.
class _Sources extends StatelessWidget {
  const _Sources(this.sources);
  final List<SourceRef> sources;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final plain = AtlasType.text(13, 20, color: c.sub);
    final linked = plain.copyWith(decoration: TextDecoration.underline, decorationColor: c.sub);
    return RuledBox(
      children: [
        const SizedBox(height: 7),
        for (final s in sources)
          Semantics(
            link: s.url != null,
            child: InkWell(
              onTap: s.url == null ? null : () => _openLink(context, s.url!),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3), // 줄 사이 6
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: sources.length > 9 ? 24 : 16,
                      child: Text('${s.n}', style: AtlasType.text(13, 20, tabular: true, color: c.brass)),
                    ),
                    Expanded(child: KeepText(s.of(lang), style: s.url == null ? plain : linked)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 링크를 바깥 앱(브라우저)으로 연다. 주소가 잘못됐거나 열 앱이 없으면 알림으로 알린다.
Future<void> _openLink(BuildContext context, String url) async {
  var ok = false;
  try {
    final uri = Uri.tryParse(url);
    if (uri != null) ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) notify(context, Msg.linkFailed.of(context.phrasesRead.lang));
}

/// 더 읽을거리 — 이 형식을 다룬 문헌. 그 아래 나라 전반과 여러 나라를 다룬 책은 접어 둔다.
class _FurtherReading extends StatelessWidget {
  const _FurtherReading(this.l, this.repo);
  final Locomotive l;
  final LocomotiveRepository repo;

  @override
  Widget build(BuildContext context) {
    final country = repo.country(l.countryCode);
    final byCountry = Reference.except(country?.references ?? const [], l.furtherReading);
    final general = Reference.except(repo.generalReferences, l.furtherReading);
    return RuledBox(
      children: [
        const SizedBox(height: 10),
        if (l.furtherReading.isEmpty)
          KeepText(context.t(Msg.noFurtherReading), style: AtlasType.text(13, 20, color: context.colors.sub)),
        for (final (i, r) in l.furtherReading.indexed) ...[
          if (i > 0) const SizedBox(height: 10),
          _Book(r),
        ],
        const SizedBox(height: 10),
        if (byCountry.isNotEmpty)
          _Folded(
            context.phrases.countryReferences(context.phrases.country(country, fallback: l.countryCode)),
            byCountry,
          ),
        if (general.isNotEmpty) _Folded(context.t(Msg.generalReferences), general),
      ],
    );
  }
}

/// 문헌 하나 — 서지와 무엇을 다루는지 한 줄. 제목과 저자는 원어 그대로 둔다.
class _Book extends StatelessWidget {
  const _Book(this.r);
  final Reference r;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final note = r.noteOf(context.lang);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KeepText('${r.citation}.', style: AtlasType.text(13, 20, color: c.sub)),
        if (note.isNotEmpty) KeepText(note, style: AtlasType.text(13, 20, color: c.faint)),
      ],
    );
  }
}

/// 접어 둔 문헌 묶음. 누르면 펼친다.
class _Folded extends StatefulWidget {
  const _Folded(this.title, this.refs);
  final String title;
  final List<Reference> refs;

  @override
  State<_Folded> createState() => _FoldedState();
}

class _FoldedState extends State<_Folded> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  children: [
                    Expanded(child: KeepText(widget.title, style: AtlasType.text(13, 20, color: c.sub))),
                    const SizedBox(width: 10),
                    Text('${widget.refs.length}',
                        style: AtlasType.text(13, 20, tabular: true, color: c.faint)),
                    const SizedBox(width: 6),
                    RotatedBox(
                      quarterTurns: _open ? 3 : 1,
                      child: AtlasIcon(AtlasIcons.chevron, size: 16, color: c.faint),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, r) in widget.refs.indexed) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _Book(r),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
