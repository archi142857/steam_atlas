import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../core/ads.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../l10n/strings.dart';
import 'common.dart';

/// 광고 자리 둘. 광고가 오기 전과 받지 못했을 때는 아무 자리도 차지하지 않는다.

/// 화면을 여는 동안 광고를 하나만 쓴다. 떠날 때 버리되, 화면에 나오지 못한 것은 두었다가 다음에 쓴다.
mixin _OneAd<T extends StatefulWidget> on State<T> {
  LoadedAd? ad;
  bool seen = false;
  AdSource? _source;
  late final AdPlace _place;
  late final int _width;

  Future<void> ask(AdPlace place, double width) async {
    final source = context.read<AdSource?>();
    if (source == null || _source != null) return;
    _source = source;
    _place = place;
    _width = width.truncate();
    final got = await source.take(_place, _width);
    if (mounted) {
      setState(() => ad = got);
    } else if (got != null) {
      source.keep(_place, _width, got);
    }
  }

  @override
  void dispose() {
    if (ad case final ad?) seen ? ad.dispose() : _source!.keep(_place, _width, ad);
    super.dispose();
  }
}

/// 항목 화면의 광고. 제원 바로 아래에 넣는다.
///
/// 읽고 있는 글이 밀리지 않게, 화면이 열리는 동안이거나 이 자리가 화면 아래쪽 밖에 있을 때만 끼운다. 이미 보이거나
/// 지나갔으면 위로 되돌아가 다시 화면 밖이 될 때까지 기다린다. 아이패드에서는 이 자리가 대개 처음부터 보인다. 그래서
/// 못 끼운 광고는 다음 항목을 열 때 쓰고, 광고가 화면에 나오면 다음에 쓸 것을 미리 받아 둔다.
class EntryAd extends StatefulWidget {
  const EntryAd({super.key});

  @override
  State<EntryAd> createState() => _EntryAdState();
}

class _EntryAdState extends State<EntryAd> with _OneAd, AutomaticKeepAliveClientMixin {
  final _view = GlobalKey();
  bool _placed = false;
  ScrollPosition? _list;

  /// 목록이 이 자리를 버렸다가 다시 만들면 광고도 새로 받게 된다. 받은 뒤에는 버리지 않게 한다.
  @override
  bool get wantKeepAlive => ad != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ask(AdPlace.entry, context.size!.width);
      if (!mounted || ad == null) return;
      updateKeepAlive();
      _list = Scrollable.of(context).position..addListener(_look);
      _look(opening: ModalRoute.of(context)?.animation?.status == AnimationStatus.forward);
    });
  }

  /// 끼우기 전에는 이 자리가, 끼운 뒤에는 광고가 화면에 나왔는지 본다.
  void _look({bool opening = false}) {
    if (!mounted || seen) return;
    final list = _list!;
    final view = _view.currentContext;
    final here = (view ?? context).findRenderObject()!;
    final top = RenderAbstractViewport.of(here).getOffsetToReveal(here, 0).offset;
    final below = top >= list.pixels + list.viewportDimension;
    if (!_placed && (below || opening)) {
      setState(() => _placed = true);
      WidgetsBinding.instance.addPostFrameCallback((_) => _look());
    } else if (view != null && !below) {
      list.removeListener(_look);
      seen = true;
      _source!.prepare(_place, _width);
    }
  }

  @override
  void dispose() {
    _list?.removeListener(_look);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return LayoutBuilder(
      builder: (context, box) {
        final ad = this.ad;
        // 화면을 돌려서 광고보다 좁아지면 뺀다. 광고를 자르거나 줄여서 보이면 안 된다
        if (ad == null || !_placed || ad.size.width > box.maxWidth) return const SizedBox.shrink();
        final c = context.colors;
        return Container(
          margin: const EdgeInsets.only(top: 28), // 절 사이의 간격과 같다
          padding: const EdgeInsets.only(top: 10, bottom: 16),
          decoration: BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: c.hairline))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KeepText(context.t(Msg.ad), style: AtlasType.text(11, 14, color: c.faint)),
              const SizedBox(height: 8),
              Center(child: SizedBox.fromSize(key: _view, size: ad.size, child: ad.view)),
            ],
          ),
        );
      },
    );
  }
}

/// 비교 화면의 광고. [show] 인 동안 화면 맨 아래에 제 자리를 따로 갖는다.
///
/// [builder] 에 `Scaffold.bottomNavigationBar` 로 쓸 막대를 준다. 광고가 없으면 null 이다.
class BottomAd extends StatefulWidget {
  const BottomAd({super.key, required this.show, required this.builder});
  final bool show;
  final Widget Function(BuildContext context, Widget? bar) builder;

  @override
  State<BottomAd> createState() => _BottomAdState();
}

class _BottomAdState extends State<BottomAd> with _OneAd {
  double get _room => MediaQuery.sizeOf(context).width - MediaQuery.paddingOf(context).horizontal;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.show) ask(AdPlace.compare, _room);
  }

  @override
  void didUpdateWidget(BottomAd old) {
    super.didUpdateWidget(old);
    if (widget.show) ask(AdPlace.compare, _room);
  }

  @override
  Widget build(BuildContext context) {
    final ad = this.ad;
    if (!widget.show || ad == null || ad.size.width > _room) return widget.builder(context, null);
    seen = true;
    final c = context.colors;
    return widget.builder(
      context,
      DecoratedBox(
        decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.hairline))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 7, 0, 6), // 선 1px 까지
            child: Center(heightFactor: 1, child: SizedBox.fromSize(size: ad.size, child: ad.view)),
          ),
        ),
      ),
    );
  }
}
