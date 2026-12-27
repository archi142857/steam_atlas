import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../core/dictionary.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../l10n/strings.dart';
import '../models/filter_query.dart';
import '../models/locomotive.dart';
import '../state/app_state.dart';
import '../widgets/atlas_icon.dart';
import '../widgets/common.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/loco_row.dart';
import '../widgets/side_index.dart';
import 'detail_screen.dart';
import 'settings_screen.dart';

/// 사전 탭 — 검색칸, 색인 탭 다섯, 표제어 목록과 오른쪽 글자 색인.
///
/// 글자를 치면 전자사전처럼 그 글자로 시작하는 첫 표제어로 옮겨 가 줄을 뒤집는다. 목록은 줄이지 않는다.
/// 그렇게 시작하는 표제어가 없을 때만 맞는 항목을 추린다(형식, 차륜 배치, 별명).
class DictionaryScreen extends StatefulWidget {
  const DictionaryScreen({super.key});

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  DictionaryOrder _order = DictionaryOrder.name;

  /// 목록의 차례는 필터·언어·색인 탭이 바뀔 때만 다시 만든다. 글자를 칠 때마다 만들지 않는다.
  Object? _madeFor;
  List<DictionarySection> _sections = const [];
  List<Locomotive> _inOrder = const [];

  /// 뒤집지 않은 줄. 글자를 칠 때 바뀌지 않은 줄은 다시 만들지 않는다.
  final _rows = <String, Widget>{};

  /// 지금 화면에 놓인 묶음들과 그 자리.
  List<DictionarySection> _shown = const [];
  final _heads = <String, GlobalKey>{};
  final _hitKey = GlobalKey();
  Locomotive? _hit;

  /// 지금 자리(색인 글자).
  final _mark = ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();
    _text.addListener(_typed);
    _scroll.addListener(_track);
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    _mark.dispose();
    super.dispose();
  }

  String _last = '';
  void _typed() {
    if (_text.text == _last) return; // 커서만 옮긴 것
    _last = _text.text;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _showHit());
  }

  double? _offsetOf(GlobalKey? key) {
    final box = key?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return null;
    return RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset;
  }

  void _jump(double offset) {
    if (!_scroll.hasClients) return;
    _scroll.jumpTo(offset.clamp(0.0, _scroll.position.maxScrollExtent));
    _track();
  }

  /// 찾은 표제어를 앞 항목 두엇이 함께 보이는 높이에 놓는다. 추린 목록은 맨 위부터 보인다.
  void _showHit() {
    if (!mounted || !_scroll.hasClients) return;
    if (_hit == null) return identical(_shown, _sections) ? _track() : _jump(0);
    final at = _offsetOf(_hitKey);
    if (at == null) return;
    final above = math.min(192.0, (_scroll.position.viewportDimension - 64) / 2);
    _jump(at - math.max(0, above));
  }

  /// 맨 위에 걸린 묶음이 지금 자리다. 찾은 표제어가 화면에 있으면 그 묶음.
  void _track() {
    if (!_scroll.hasClients || _shown.isEmpty) return;
    final top = _scroll.offset;
    if (_hit case final hit?) {
      final at = _offsetOf(_hitKey);
      if (at != null && at >= top && at < top + _scroll.position.viewportDimension) {
        _mark.value = _shown.firstWhere((s) => s.items.contains(hit)).label;
        return;
      }
    }
    var label = _shown.first.label;
    for (final s in _shown) {
      final at = _offsetOf(_heads[s.label]);
      if (at == null || at > top + 1) break;
      label = s.label;
    }
    _mark.value = label;
  }

  void _open(Locomotive l) {
    FocusManager.instance.primaryFocus?.unfocus();
    DetailScreen.push(context, l.id);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<AppState>().repo!;
    final query = context.select<AppState, FilterQuery>((a) => a.query);
    final lang = context.lang;

    final madeFor = (query, lang, _order);
    if (_madeFor != madeFor) {
      _madeFor = madeFor;
      _sections = Dictionary.sections(repo, repo.query(query), _order, lang);
      _inOrder = [for (final s in _sections) ...s.items];
      _rows.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) => _showHit());
    }

    final typed = _text.text.trim();
    _hit = Dictionary.headword(_inOrder, typed, lang);
    _shown = typed.isEmpty || _hit != null
        ? _sections
        : Dictionary.sections(repo, Dictionary.matches(_inOrder, typed), _order, lang);

    final indexed = _order == DictionaryOrder.name && _shown.isNotEmpty;
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WideBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SearchRow(controller: _text, onSubmitted: _submit, active: query.activeCount),
                _IndexTabs(
                  value: _order,
                  onChanged: (o) {
                    if (o == _order) return;
                    setState(() => _order = o);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (_hit == null) _jump(0);
                    });
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: _shown.isEmpty
                ? WideBox(child: _empty(context, query, typed))
                : Stack(
                    children: [
                      Positioned.fill(child: InkArea(child: _list(indexed))),
                      if (indexed)
                        Positioned.fill(
                          child: WideBox(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: SideIndex(
                                labels: Dictionary.marks(lang),
                                present: {for (final s in _shown) s.label},
                                current: _mark,
                                onPick: (label) {
                                  final at = _offsetOf(_heads[label]);
                                  if (at == null) return;
                                  // 묶음 선은 탭 줄의 선 밑으로 넣는다. 맨 처음 묶음에는 선이 없다
                                  _jump(label == _shown.first.label ? at : at + 1);
                                  _mark.value = label; // 목록 끝이라 맨 위까지 못 올라와도 고른 글자를 보인다
                                },
                                letterSize: lang == Lang.ko ? 11 : 10,
                                letterLine: lang == Lang.ko ? 13 : 12,
                                margin: lang == Lang.ko ? 10 : 8,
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

  Widget _list(bool indexed) {
    final right = indexed ? 36.0 : 20.0;
    return SingleChildScrollView(
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(bottom: 24),
      child: WideBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, s) in _shown.indexed)
              RepaintBoundary(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SectionHead(
                      s.label,
                      key: _heads.putIfAbsent(s.label, GlobalKey.new),
                      first: i == 0,
                      mark: indexed,
                      right: right,
                    ),
                    for (final l in s.items)
                      if (l == _hit)
                        LocoRow(key: _hitKey, loco: l, selected: true, right: right, onTap: () => _open(l))
                      else
                        _rows.putIfAbsent(
                          l.id,
                          () => LocoRow(key: ValueKey(l.id), loco: l, right: right, onTap: () => _open(l)),
                        ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 자판의 '검색' — 찾은 표제어나 하나뿐인 항목을 연다.
  void _submit() {
    if (_hit case final hit?) return _open(hit);
    if (_text.text.trim().isEmpty) return;
    final only = [for (final s in _shown) ...s.items];
    if (only.length == 1) _open(only.single);
  }

  Widget _empty(BuildContext context, FilterQuery query, String typed) {
    final filtered = query.activeCount > 0;
    return EmptyNote(
      context.t(typed.isEmpty ? Msg.noFilterMatch : Msg.noMatch),
      action: filtered ? context.t(Msg.resetFilter) : null,
      onAction: filtered ? context.read<AppState>().clearFilters : null,
    );
  }
}

/// 검색칸, 필터, 설정.
class _SearchRow extends StatelessWidget {
  const _SearchRow({required this.controller, required this.onSubmitted, required this.active});
  final TextEditingController controller;
  final VoidCallback onSubmitted;
  final int active;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 12, 0),
      child: Row(
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(color: c.field, borderRadius: BorderRadius.circular(12)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    const SizedBox(width: 14),
                    AtlasIcon(AtlasIcons.search, size: 20, color: c.faint),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Semantics(
                        label: context.t(Msg.searchLabel),
                        child: TextField(
                          controller: controller,
                          autocorrect: false,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => onSubmitted(),
                          cursorColor: c.brass,
                          cursorWidth: 2,
                          cursorHeight: 22,
                          style: AtlasType.text(17, 24, color: c.ink),
                          decoration: InputDecoration(
                            isCollapsed: true,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 12),
                            hintText: context.t(Msg.searchHint),
                            hintStyle: AtlasType.text(16, 24, color: c.faint),
                            hintMaxLines: 1,
                          ),
                        ),
                      ),
                    ),
                    ListenableBuilder(
                      listenable: controller,
                      builder: (context, _) => controller.text.isEmpty
                          ? const SizedBox(width: 14)
                          : Padding(
                              padding: const EdgeInsets.only(right: 2),
                              child: IconTap(
                                label: context.t(Msg.clear),
                                onTap: controller.clear,
                                child: const ClearIcon(),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          TextTap(
            context.phrases.filterButton(active),
            strong: active > 0,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            onTap: () => showFilterSheet(context),
          ),
          const SizedBox(width: 4),
          IconTap(
            label: context.t(Msg.settings),
            onTap: () => SettingsScreen.push(context),
            child: AtlasIcon(AtlasIcons.settings, color: c.sub),
          ),
        ],
      ),
    );
  }
}

/// 색인 탭 — 고른 것은 굵게, 아래에 2px 선.
class _IndexTabs extends StatelessWidget {
  const _IndexTabs({required this.value, required this.onChanged});
  final DictionaryOrder value;
  final ValueChanged<DictionaryOrder> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.hairline))),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 1),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 9), // 탭 하나의 좌우 11 과 합쳐 20
          child: Row(
            children: [
              for (final o in DictionaryOrder.values)
                Semantics(
                  button: true,
                  selected: o == value,
                  child: InkWell(
                    onTap: () => onChanged(o),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      child: Container(
                        padding: EdgeInsets.only(top: 14, bottom: o == value ? 10 : 12),
                        decoration: o == value
                            ? BoxDecoration(border: Border(bottom: BorderSide(color: c.ink, width: 2)))
                            : null,
                        child: Text(
                          context.t(o.label),
                          style: AtlasType.text(
                            15,
                            22,
                            weight: o == value ? FontWeight.w700 : FontWeight.w400,
                            color: o == value ? c.ink : c.faint,
                          ),
                        ),
                      ),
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

/// 묶음 머리 — 자모(놋쇠색)나 나라·시대 이름.
class _SectionHead extends StatelessWidget {
  const _SectionHead(this.label, {super.key, required this.first, required this.mark, required this.right});
  final String label;
  final bool first;
  final bool mark;
  final double right;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final head = Container(
      padding: EdgeInsets.fromLTRB(20, 4, right, 4),
      alignment: Alignment.centerLeft,
      child: Semantics(
        header: true,
        child: Text(label, style: AtlasType.name(15, 22, color: mark ? c.brass : c.ink)),
      ),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 32),
      child: first ? head : LineAbove(right: mark ? SideIndex.touchWidth : 0, child: head),
    );
  }
}
