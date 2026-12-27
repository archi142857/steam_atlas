import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/entry_kind.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../l10n/strings.dart';
import '../models/locomotive.dart';
import '../state/app_state.dart';
import '../widgets/ad_slots.dart';
import '../widgets/common.dart';
import '../widgets/loco_illustration.dart';
import '../widgets/loco_row.dart';
import 'detail_screen.dart';

/// 두 량을 나란히 놓고 견준다. 견줄 수 있는 숫자는 큰 쪽을 굵게, 작은 쪽은 흐리게 적는다.
///
/// 견주지 않는 것: 한쪽이라도 값이 없는 칸, 잰 기준이 다르거나 모르는 중량, 수량.
class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key});

  static Future<void> push(BuildContext context) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar(); // 나란히 보기를 권하는 알림
    return Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CompareScreen()));
  }

  static const _labelWidth = 88.0;
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final locos = context.select<AppState, List<Locomotive>>((a) => a.compareLocos);
    return BottomAd(
      show: locos.length == 2,
      builder: (context, ad) => Scaffold(
        bottomNavigationBar: ad,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WideBox(child: PageHeader(title: context.t(Msg.compare))),
              Expanded(
                child: locos.length < 2
                    ? WideBox(child: EmptyNote(context.t(locos.isEmpty ? Msg.noCompare : Msg.oneMore)))
                    : InkArea(
                        child: WideList(
                          side: 16,
                          top: 4,
                          bottom: 32 + (ad == null ? MediaQuery.paddingOf(context).bottom : 0),
                          children: [
                            _Heads(locos[0], locos[1]),
                            const SizedBox(height: 16),
                            _CompareTable(locos[0], locos[1]),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 두 량의 그림과 이름. 두 량 다 삽화가 있으면 같은 축척으로 그린다. 누르면 그 항목을 연다.
class _Heads extends StatelessWidget {
  const _Heads(this.a, this.b);
  final Locomotive a;
  final Locomotive b;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final va = app.illustrationFor(a.id), vb = app.illustrationFor(b.id);
    return LayoutBuilder(
      builder: (context, box) {
        final width = (box.maxWidth - CompareScreen._labelWidth - CompareScreen._gap * 2) / 2;
        final frame = Size(width, 38);
        return SameScale(
          box: frame,
          paths: [
            if (va != null && vb != null) ...[
              IllustrationSilhouette.pathOf(a.id, va),
              IllustrationSilhouette.pathOf(b.id, vb),
            ],
          ],
          builder: (context, sizes) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(width: CompareScreen._labelWidth),
              for (final (i, l) in [a, b].indexed) ...[
                const SizedBox(width: CompareScreen._gap),
                SizedBox(width: width, child: _Head(l, sizes.length == 2 ? sizes[i] : frame, width)),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Head extends StatelessWidget {
  const _Head(this.l, this.picture, this.width);
  final Locomotive l;
  final Size picture;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => DetailScreen.push(context, l.id),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LineBelow(
                child: Container(
                  height: 49,
                  alignment: Alignment.bottomLeft,
                  padding: const EdgeInsets.only(bottom: 6),
                  child: LocoThumb(l, width: picture.width, height: picture.height),
                ),
              ),
              const SizedBox(height: 8),
              FitText(l.nameOf(context.lang), width: width, style: AtlasType.name(17, 23, color: c.ink)),
              KeepText(locoSubtitle(context, l), style: AtlasType.text(12, 17, color: c.faint)),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompareTable extends StatelessWidget {
  const _CompareTable(this.a, this.b);
  final Locomotive a;
  final Locomotive b;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final p = context.phrases;
    final sa = a.specs, sb = b.specs;

    // 중량은 둘 다 같은 기준(기관차만 / 탄수차 포함)으로 쟀을 때만 견준다
    final basis = sa.weightBasis;
    final bothWeighed = sa.weightT != null && sb.weightT != null;
    final sameBasis = bothWeighed && basis != null && basis == sb.weightBasis;

    _Cell text(String? s) => _Cell(s);
    List<_Cell> numbers(num? x, num? y, String unit) {
      final judged = x != null && y != null && x != y;
      return [
        for (final (v, other) in [(x, y), (y, x)])
          v == null ? const _Cell(null) : _Cell(Fmt.plain(v), unit: unit, larger: judged ? v > other! : null),
      ];
    }

    final rows = <(Msg, List<_Cell>)>[
      (Msg.topSpeed, numbers(sa.topSpeedKmh, sb.topSpeedKmh, 'km/h')),
      if (sa.recordSpeedKmh != null || sb.recordSpeedKmh != null)
        (Msg.recordSpeed, numbers(sa.recordSpeedKmh, sb.recordSpeedKmh, 'km/h')),
      (Msg.tractiveEffort, numbers(sa.tractiveEffortKn, sb.tractiveEffortKn, 'kN')),
      (Msg.powerOutput, numbers(sa.powerKw, sb.powerKw, 'kW')),
      (
        Msg.weight,
        sameBasis
            ? numbers(sa.weightT, sb.weightT, 't')
            : [
                // 기준이 다르면 무엇을 잰 값인지 칸마다 적는다
                for (final s in [sa, sb])
                  s.weightT == null
                      ? const _Cell(null)
                      : _Cell(Fmt.plain(s.weightT!),
                          unit: ['t', if (s.weightBasis != null) s.weightBasis!.label(lang)].join(', ')),
              ],
      ),
      (Msg.driverDiameter, numbers(sa.driverDiameterMm, sb.driverDiameterMm, 'mm')),
      (Msg.boilerPressure, numbers(sa.boilerPressureBar, sb.boilerPressureBar, 'bar')),
      (
        Msg.cylinderLayout,
        [
          for (final n in [sa.cylinders, sb.cylinders])
            _Cell(n == null ? null : p.cylinderCount(n), plain: true)
        ],
      ),
    ];
    final anyLarger = rows.any((r) => r.$2.any((c) => c.larger != null));

    final notes = [
      if (anyLarger) context.t(Msg.boldIsLarger),
      if (sameBasis)
        context.t(basis == WeightBasis.loco ? Msg.weightSameBasis : Msg.weightSameBasisTender)
      else if (bothWeighed)
        context
            .t(basis == null || sb.weightBasis == null ? Msg.weightUnknownBasis : Msg.weightDifferentBasis),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RuledBox(
          children: [
            _Row(Msg.wheelArrangement, [text(a.wheel.whyte), text(b.wheel.whyte)]),
            _Row(Msg.built, [text(p.built(a)), text(p.built(b))]),
            _Row(
              a.countsClass || b.countsClass ? Msg.classTotal : Msg.numberBuilt,
              [text(a.quantityLabel(lang)), text(b.quantityLabel(lang))],
            ),
            _Row(Msg.status, [text(a.status.label(lang)), text(b.status.label(lang))], strong: true),
            for (final (label, cells) in rows) _Row(label, cells),
          ],
        ),
        if (notes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: KeepText(notes.join(' '), style: AtlasType.text(12, 18, color: context.colors.faint)),
          ),
      ],
    );
  }
}

/// 견줌표의 값 하나. [text] 가 null 이면 '자료 없음'.
class _Cell {
  const _Cell(this.text, {this.unit = '', this.larger, this.plain = false});
  final String? text;
  final String unit;

  /// 큰 쪽이면 true, 작은 쪽이면 false, 견주지 않으면 null.
  final bool? larger;

  /// 제원 칸이지만 단위가 없는 값(실린더 수).
  final bool plain;
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.cells, {this.strong = false});
  final Msg label;
  final List<_Cell> cells;

  /// 아래 선을 굵게 — 항목의 사실과 제원을 가른다.
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    Widget value(_Cell v) {
      if (v.text == null) {
        return KeepText(context.t(Msg.noData), style: AtlasType.text(13, 22, color: c.faint));
      }
      final spec = v.unit.isNotEmpty || v.plain;
      final color = spec && v.larger != true ? c.sub : c.ink;
      if (v.unit.isEmpty) {
        return KeepText(v.text!, style: AtlasType.text(15, 22, tabular: true, color: color));
      }
      return Text.rich(
        TextSpan(
          text: v.text,
          style: TextStyle(fontWeight: v.larger == true ? FontWeight.w700 : FontWeight.w400),
          children: [
            const WidgetSpan(child: SizedBox(width: 4)),
            TextSpan(
              text: Fmt.keepAll(v.unit),
              style: TextStyle(fontSize: 12, height: 22 / 12, fontWeight: FontWeight.w400, color: c.faint),
            ),
          ],
        ),
        style: AtlasType.text(15, 22, tabular: true, color: color),
        semanticsLabel: '${v.text} ${v.unit}',
      );
    }

    return LineBelow(
      strong: strong,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            SizedBox(
              width: CompareScreen._labelWidth,
              child: KeepText(context.t(label), style: AtlasType.text(13, 18, color: c.faint)),
            ),
            for (final v in cells) ...[
              const SizedBox(width: CompareScreen._gap),
              Expanded(child: value(v)),
            ],
          ],
        ),
      ),
    );
  }
}
