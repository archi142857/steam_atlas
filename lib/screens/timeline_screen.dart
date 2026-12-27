import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../core/dictionary.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../l10n/strings.dart';
import '../models/filter_query.dart';
import '../models/locomotive.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/loco_row.dart';
import '../widgets/side_index.dart';
import 'detail_screen.dart';

/// 연표 탭 — 시대마다 묶어 제작 연도순으로. 오른쪽 연도 자를 누르거나 끌면 그 해로 간다.
class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key});

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  /// 연도 자의 눈금.
  static final _marks = [for (var y = 1800; y <= 2000; y += 25) '$y'];

  final _scroll = ScrollController();
  final _mark = ValueNotifier<String?>(null);

  Object? _madeFor;
  Map<Era, List<Locomotive>> _groups = const {};
  List<Locomotive> _inOrder = const [];
  final _rowKeys = <String, GlobalKey>{};
  final _eraKeys = <String, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_track);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _mark.dispose();
    super.dispose();
  }

  double? _offsetOf(GlobalKey? key) {
    final box = key?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return null;
    return RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset;
  }

  /// 지금 자리 — 목록 처음에서는 맨 윗줄, 끝에서는 맨 아랫줄의 연도에 가장 가까운 눈금.
  void _track() {
    if (!_scroll.hasClients || _inOrder.isEmpty) return;
    final pos = _scroll.position;
    final along = pos.maxScrollExtent <= 0 ? 0.0 : (pos.pixels / pos.maxScrollExtent).clamp(0.0, 1.0);
    final line = pos.pixels + pos.viewportDimension * along;
    // 줄은 위에서 아래로 놓이므로 반씩 좁혀 찾는다
    var lo = 0, hi = _inOrder.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) ~/ 2;
      final at = _offsetOf(_rowKeys[_inOrder[mid].id]);
      if (at == null) return;
      if (at <= line) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    final year = Dictionary.yearOf(_inOrder[lo]);
    _mark.value = '${((year / 25).round() * 25).clamp(1800, 2000)}';
  }

  /// [mark] 해나 그 뒤에 만든 첫 기관차로 간다. 시대의 첫 줄이면 시대 머리부터 보인다.
  void _jump(String mark) {
    if (_inOrder.isEmpty) return;
    final year = int.parse(mark);
    final target = _inOrder.firstWhere((l) => Dictionary.yearOf(l) >= year, orElse: () => _inOrder.last);
    final firstOfEra = _groups.entries.where((e) => e.value.first == target).firstOrNull;
    var at = _offsetOf(firstOfEra == null ? _rowKeys[target.id] : _eraKeys[firstOfEra.key.id]);
    if (at == null) return;
    // 시대 머리 위의 여백과 선은 위쪽 머리의 선 밑으로 넣는다. 맨 처음 시대에는 없다
    if (firstOfEra != null && target != _inOrder.first) at += _EraHead.gap + 1;
    _scroll.jumpTo(at.clamp(0.0, _scroll.position.maxScrollExtent));
    _mark.value = mark;
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<AppState>().repo!;
    final query = context.select<AppState, FilterQuery>((a) => a.query);
    final p = context.phrases;
    if (_madeFor != (query, p.lang)) {
      _madeFor = (query, p.lang);
      _groups = repo.groupedByEra(query);
      for (final group in _groups.values) {
        group.sort((a, b) => Dictionary.byYear(a, b, p.lang));
      }
      _inOrder = [for (final g in _groups.values) ...g];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _track();
      });
    }

    final c = context.colors;
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WideBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TabHeader(
                  title: context.t(Msg.tabTimeline),
                  trailing: [
                    TextTap(
                      p.filterButton(query.activeCount),
                      strong: query.activeCount > 0,
                      onTap: () => showFilterSheet(context),
                    ),
                  ],
                ),
                LineBelow(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: KeepText(
                      p.byYear(_inOrder.length),
                      style: AtlasType.text(13, 18, tabular: true, color: c.faint),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _inOrder.isEmpty
                ? WideBox(
                    child: EmptyNote(
                      context.t(Msg.noFilterMatch),
                      action: context.t(Msg.resetFilter),
                      onAction: context.read<AppState>().clearFilters,
                    ),
                  )
                : Stack(
                    children: [
                      // 연도와 그림 사이의 세로선
                      Positioned.fill(
                        child: WideBox(
                          child: Align(
                            alignment: Alignment.topLeft,
                            child: Container(
                              margin: const EdgeInsets.only(left: 71),
                              width: 1,
                              height: double.infinity,
                              color: c.hairline,
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: InkArea(
                          child: SingleChildScrollView(
                            controller: _scroll,
                            padding: const EdgeInsets.only(bottom: 24),
                            child: WideBox(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final (i, MapEntry(key: era, value: locos)) in _groups.entries.indexed)
                                    RepaintBoundary(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          _EraHead(
                                            era,
                                            locos.length,
                                            key: _eraKeys.putIfAbsent(era.id, GlobalKey.new),
                                            first: i == 0,
                                          ),
                                          for (final l in locos)
                                            _TimelineRow(l, key: _rowKeys.putIfAbsent(l.id, GlobalKey.new)),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: WideBox(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: SideIndex(
                              labels: _marks,
                              present: _marks.toSet(),
                              current: _mark,
                              onPick: _jump,
                              letterSize: 10,
                              letterLine: 12,
                              width: 28,
                              right: 4,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// 시대 머리 — 이름, 기간과 수, 설명 한두 문장.
class _EraHead extends StatelessWidget {
  const _EraHead(this.era, this.count, {super.key, required this.first});
  final Era era;
  final int count;
  final bool first;

  /// 위 여백. 그 아래에 1px 선이 있다.
  static const gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final p = context.phrases;
    final note = p.eraNote(era);
    final head = Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 36, 12),
      color: c.bg, // 세로선은 시대 머리에서 끊긴다
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              text: Fmt.keepAll(p.era(era)),
              children: [
                const WidgetSpan(child: SizedBox(width: 10)),
                TextSpan(
                  text: Fmt.keepAll(p.eraRange(era, count)),
                  style: AtlasType.text(13, 18, tabular: true, color: c.faint),
                ),
              ],
            ),
            style: AtlasType.name(19, 26, color: c.ink),
            semanticsLabel: '${p.era(era)}, ${p.eraRange(era, count)}',
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 4),
            KeepText(note, style: AtlasType.text(13, 20, color: c.sub)),
          ],
        ],
      ),
    );
    if (first) return head;
    return Padding(
      padding: const EdgeInsets.only(top: gap),
      child: LineAbove(right: SideIndex.touchWidth, strong: true, child: head),
    );
  }
}

/// 연표의 한 줄 — 연도, 그림, 이름과 나라·차륜 배치.
class _TimelineRow extends StatelessWidget {
  const _TimelineRow(this.l, {super.key});
  final Locomotive l;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final country = context.phrases.country(
      context.read<AppState>().repo?.country(l.countryCode),
      fallback: l.countryCode,
    );
    final small = AtlasType.text(13, 18, tabular: true, color: c.faint);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => DetailScreen.push(context, l.id),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 9, 36, 9),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        locoYear(l),
                        style: AtlasType.text(15, 22, weight: FontWeight.w500, tabular: true, color: c.ink),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  LocoThumb(l),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        KeepText(l.nameOf(context.lang), style: AtlasType.name(16, 22, color: c.ink)),
                        Wrap(
                          spacing: 10,
                          children: [KeepText(country, style: small), Text(l.wheel.whyte, style: small)],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
