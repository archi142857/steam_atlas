import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/dictionary.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../l10n/strings.dart';
import '../models/locomotive.dart';
import '../state/app_state.dart';
import 'atlas_icon.dart';
import 'common.dart';

/// 필터 시트를 연다. 사전, 연표, 지도가 같은 시트와 같은 조건을 쓴다.
Future<void> showFilterSheet(BuildContext context) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showAtlasSheet<void>(context, builder: (_) => const FilterSheet());
}

/// 아래에서 올라오는 시트 — 위 모서리 14, 그림자 없음, 뒤는 옅은 막. 높이는 상태 막대 아래 16 까지다.
/// [fit] 이면 내용만큼만 올라온다.
Future<T?> showAtlasSheet<T>(BuildContext context, {required WidgetBuilder builder, bool fit = false}) {
  // 탭 화면은 SafeArea 안이라 위 여백이 0 으로 보인다. 화면 전체의 값은 내비게이터에서 읽는다.
  final top = MediaQuery.paddingOf(Navigator.of(context).context).top + 16;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.bg,
    barrierColor: AppTheme.sheetScrim,
    elevation: 0,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
    builder: (context) {
      final height = MediaQuery.sizeOf(context).height - top;
      return ConstrainedBox(
        constraints: BoxConstraints(minHeight: fit ? 0 : height, maxHeight: height),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(top: 8),
                decoration: BoxDecoration(
                  color: context.colors.ghost,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Flexible(fit: fit ? FlexFit.loose : FlexFit.tight, child: builder(context)),
          ],
        ),
      );
    },
  );
}

class FilterSheet extends StatelessWidget {
  const FilterSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final repo = app.repo!;
    final q = app.query;
    final c = context.colors;
    final p = context.phrases;
    final en = p.lang == Lang.en;
    int count(bool Function(Locomotive) test) => repo.all.where(test).length;
    final countries = repo.countries.where((k) => repo.countFor(k.code) > 0).toList()
      ..sort((a, b) => Dictionary.compare(p.country(a), p.country(b)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.only(left: 20, right: 12),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      context.t(Msg.filter),
                      style: AtlasType.name(22, 30, weight: FontWeight.w700, color: c.ink),
                    ),
                  ),
                ),
                TextTap(context.t(Msg.reset), onTap: app.clearFilters),
              ],
            ),
          ),
        ),
        Expanded(
          child: InkArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Head(context.t(Msg.country), top: 6),
                  _Chips(
                    // 폭 320 에 넷을 놓으면 '아르헨티나'가 갈린다
                    columns: en || MediaQuery.sizeOf(context).width < 340 ? 3 : 4,
                    children: [
                      for (final k in countries)
                        _Chip(
                          p.country(k),
                          repo.countFor(k.code),
                          selected: q.countries.contains(k.code),
                          onTap: () => app.toggleCountry(k.code),
                        ),
                    ],
                  ),
                  _Head(context.t(Msg.era)),
                  _Chips(
                    columns: 3,
                    children: [
                      for (final e in repo.eras)
                        _Chip(
                          p.era(e),
                          count((l) => l.eraId == e.id),
                          selected: q.eras.contains(e.id),
                          onTap: () => app.toggleEra(e.id),
                        ),
                    ],
                  ),
                  _Head(context.t(Msg.status)),
                  _Chips(
                    columns: 3,
                    children: [
                      for (final s in Dictionary.statusOrder)
                        _Chip(
                          s.label(p.lang),
                          count((l) => l.status == s),
                          selected: q.statuses.contains(s),
                          onTap: () => app.toggleStatus(s),
                        ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  RuledBox(
                    children: [
                      LineBelow(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Row(
                            children: [
                              Expanded(
                                child: KeepText(
                                  context.t(Msg.notableOnly),
                                  style: AtlasType.text(15, 22, color: c.ink),
                                ),
                              ),
                              AtlasSwitch(
                                value: q.iconicOnly,
                                label: context.t(Msg.notableOnly),
                                onChanged: (v) => app.setQuery(app.query.copyWith(iconicOnly: v)),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _More(
                        title: context.t(Msg.liveryColor),
                        chosen: [
                          for (final f in repo.availableLiveryFamilies)
                            if (q.liveryFamilies.contains(f)) p.liveryFamily(f),
                        ],
                        columns: 3,
                        children: [
                          for (final f in repo.availableLiveryFamilies)
                            _Chip(
                              p.liveryFamily(f),
                              repo.countLiveryFamily(f),
                              selected: q.liveryFamilies.contains(f),
                              onTap: () => app.toggleLiveryFamily(f),
                            ),
                        ],
                      ),
                      _More(
                        title: context.t(Msg.shape),
                        chosen: [
                          for (final s in repo.availableShapes)
                            if (q.shapes.contains(s.id)) p.shape(s),
                        ],
                        columns: 2,
                        children: [
                          for (final s in repo.availableShapes)
                            _Chip(
                              p.shape(s),
                              repo.countShape(s.id),
                              selected: q.shapes.contains(s.id),
                              onTap: () => app.toggleShape(s.id),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 13, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: KeepText(context.t(Msg.filterScope), style: AtlasType.text(13, 18, color: c.sub)),
                  ),
                  const SizedBox(width: 12),
                  SolidTap(p.show(app.results.length), onTap: () => Navigator.of(context).pop()),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Head extends StatelessWidget {
  const _Head(this.text, {this.top = 22});
  final String text;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: top, bottom: 8),
        child: Semantics(
          header: true,
          child: Text(text, style: AtlasType.name(16, 22, color: context.colors.ink)),
        ),
      );
}

/// 같은 폭의 칸을 [columns] 개씩 줄지어 놓는다. 한 줄의 칸은 높이가 같다.
class _Chips extends StatelessWidget {
  const _Chips({required this.columns, required this.children});
  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // 글자를 크게 쓰면 한 줄에 하나 덜 놓는다
    final columns = MediaQuery.textScalerOf(context).scale(13) > 16.5 ? this.columns - 1 : this.columns;
    return Column(
      children: [
        for (var i = 0; i < children.length; i += columns)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var k = i; k < i + columns; k++) ...[
                    if (k > i) const SizedBox(width: 6),
                    Expanded(child: k < children.length ? children[k] : const SizedBox.shrink()),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// 고르는 칸 — 이름과 몇 량인지. 고르면 뒤집는다.
class _Chip extends StatelessWidget {
  const _Chip(this.label, this.count, {required this.selected, required this.onTap});
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? c.ink : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(color: selected ? c.ink : c.chipEdge),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 36),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Text.rich(
                TextSpan(
                  text: Fmt.keepAll(label),
                  children: [
                    TextSpan(
                      text: ' $count',
                      style: TextStyle(color: selected ? c.onInkSub : c.faint, fontWeight: FontWeight.w400),
                    ),
                  ],
                ),
                semanticsLabel: '$label $count',
                textAlign: TextAlign.center,
                style: AtlasType.text(
                  13,
                  18,
                  tabular: true,
                  weight: selected ? FontWeight.w500 : FontWeight.w400,
                  color: selected ? c.onInk : c.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 접어 둔 조건 한 줄(도색 계열, 생김새). 오른쪽에 고른 것을 적고, 누르면 아래에 칸을 펼친다.
class _More extends StatefulWidget {
  const _More({required this.title, required this.chosen, required this.columns, required this.children});
  final String title;
  final List<String> chosen;
  final int columns;
  final List<Widget> children;

  @override
  State<_More> createState() => _MoreState();
}

class _MoreState extends State<_More> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LineBelow(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Semantics(
              button: true,
              expanded: _open,
              child: InkWell(
                onTap: () => setState(() => _open = !_open),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    children: [
                      KeepText(widget.title, style: AtlasType.text(15, 22, color: c.ink)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: KeepText(
                          widget.chosen.isEmpty ? context.t(Msg.all) : widget.chosen.join(', '),
                          textAlign: TextAlign.end,
                          style: AtlasType.text(13, 18, color: widget.chosen.isEmpty ? c.faint : c.ink),
                        ),
                      ),
                      const SizedBox(width: 8),
                      RotatedBox(
                        quarterTurns: _open ? 1 : 0,
                        child: AtlasIcon(AtlasIcons.chevron, size: 16, color: c.faint),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 12),
              child: _Chips(columns: widget.columns, children: widget.children),
            ),
        ],
      ),
    );
  }
}
