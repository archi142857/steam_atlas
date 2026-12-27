import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../l10n/strings.dart';
import 'atlas_icon.dart';

/// 확정안 화면들이 함께 쓰는 작은 부품.

/// 낱말 중간에서 줄이 바뀌지 않는 글(시안의 `word-break: keep-all`).
///
/// 줄바꿈을 막는 보이지 않는 글자([Fmt.keepAll])는 화면에만 쓰고, 화면 읽기 도구에는 원래 글을 준다.
class KeepText extends StatelessWidget {
  const KeepText(this.data, {super.key, this.style, this.textAlign, this.maxLines});
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => Text(
        Fmt.keepAll(data),
        semanticsLabel: data,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        softWrap: maxLines != 1,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
      );
}

/// 칸보다 긴 낱말이 가운데에서 갈리지 않게, 그 낱말이 들어갈 만큼만 글자를 줄이는 글. 줄 높이는 그대로 둔다.
///
/// 좁은 전화기나 큰 글자에서 'Operational' 과 '1937~1948' 이 갈리는 것을 막는다. [width] 는 칸의 안쪽 폭이다.
/// 높이를 맞추려고 칸을 먼저 재는 표([IntrinsicHeight])에서는 LayoutBuilder 를 쓸 수 없어서 폭을 받는다.
class FitText extends StatelessWidget {
  const FitText(this.data, {super.key, required this.width, required this.style});
  final String data;
  final double width;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final text = Fmt.keepAll(data);
    final size = MediaQuery.textScalerOf(context).scale(style.fontSize!);
    final painter = TextPainter(
      text: TextSpan(text: text, style: style.copyWith(fontSize: size)),
      textDirection: Directionality.of(context),
    )..layout();
    final k = math.min(1.0, (width - 1) / painter.minIntrinsicWidth); // 가장 긴 낱말의 폭
    painter.dispose();
    return Text(
      text,
      semanticsLabel: data,
      style: style.copyWith(fontSize: size * k, height: style.height! / k),
      textScaler: TextScaler.noScaling,
    );
  }
}

/// 목록 자리. 누른 표시가 여기에 그려지고, 위의 머리나 아래 막대로 번지지 않는다.
class InkArea extends StatelessWidget {
  const InkArea({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Material(type: MaterialType.transparency, clipBehavior: Clip.hardEdge, child: child);
}

/// 넓은 화면(아이패드, 가로로 눕힌 전화기)에서 내용의 폭을 [max] 로 하고 가운데에 놓는다. 글줄이 너무 길어지지 않는다.
///
/// 화면 폭이 [from] 보다 좁으면 폭을 다 쓴다. 창 크기나 방향이 바뀌어도 위젯의 짜임이 같아서 보던 자리를 잃지 않는다.
/// 목록에서는 스크롤 안쪽에 둔다([WideList]). 그래야 상자 밖의 빈 곳을 밀어도 목록이 움직인다.
class WideBox extends StatelessWidget {
  const WideBox({super.key, this.max = reading, required this.child});
  final double max;
  final Widget child;

  /// 이 폭부터 넓은 화면으로 친다. 펼친 폴드(750)는 좁은 화면이다.
  static const from = 840.0;

  /// 글, 표, 목록. 좌우 여백까지 넣은 폭이다.
  static const reading = 720.0;

  /// 항목 화면의 단추 줄과 삽화. 삽화가 960 이 되도록 좌우 여백 14 를 더한다.
  static const picture = 960.0 + 14 * 2;

  static bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= from;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: SizedBox(width: isWide(context) ? max : double.infinity, child: child),
      );
}

/// 세로로 넘기는 화면의 내용. 좌우 여백은 [side] 이고, 넓은 화면에서는 [WideBox] 안에 놓인다.
class WideList extends StatelessWidget {
  const WideList({super.key, required this.side, this.top = 0, required this.bottom, required this.children});
  final double side;
  final double top;
  final double bottom;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
        padding: EdgeInsets.only(top: top, bottom: bottom),
        children: [
          WideBox(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: side),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
            ),
          ),
        ],
      );
}

/// 보이는 크기는 그대로 두고 위아래로 [reach] 만큼 더 눌리는 단추. 손가락이 닿는 자리를 44 로 맞출 때 쓴다.
///
/// 누른 표시는 [child] 의 [InkWell] 이 보인다. 화면 읽기 도구에는 이 단추 하나로 보이게 그 InkWell 은 읽지 않게 한다.
class _Reach extends StatelessWidget {
  const _Reach(this.reach, {this.selected, required this.onTap, this.onLongPress, required this.child});
  final double reach;
  final bool? selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(padding: EdgeInsets.symmetric(vertical: reach), child: child),
        ),
      );
}

/// 탭 화면의 머리 — 큰 제목과 오른쪽 단추(높이 56).
class TabHeader extends StatelessWidget {
  const TabHeader({super.key, required this.title, this.trailing = const []});
  final String title;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.only(left: 20, right: 12),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title,
                      style: AtlasType.name(26, 34, weight: FontWeight.w700, color: context.colors.ink)),
                ),
              ),
              ...trailing,
            ],
          ),
        ),
      );
}

/// 안쪽 화면의 머리 — 뒤로 단추, 제목, 오른쪽 단추(높이 52).
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, this.title, this.trailing = const []});
  final String? title;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              IconTap(
                label: context.t(Msg.back),
                onTap: () => Navigator.of(context).maybePop(),
                child: const AtlasIcon(AtlasIcons.back, size: 24),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: title == null
                    ? const SizedBox.shrink()
                    : Semantics(
                        header: true,
                        child: Text(title!,
                            style:
                                AtlasType.name(22, 30, weight: FontWeight.w700, color: context.colors.ink)),
                      ),
              ),
              ...trailing,
            ],
          ),
        ),
      );
}

/// 아이콘 단추(44×44).
class IconTap extends StatelessWidget {
  const IconTap({super.key, required this.label, required this.onTap, required this.child});
  final String label;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: InkResponse(
          onTap: onTap,
          radius: 22,
          child: SizedBox.square(dimension: 44, child: Center(child: child)),
        ),
      );
}

/// 머리의 글자 단추('필터', '비교', '편집').
class TextTap extends StatelessWidget {
  const TextTap(
    this.text, {
    super.key,
    required this.onTap,
    this.size = 15,
    this.line = 22,
    this.padding = const EdgeInsets.only(left: 10, right: 8), // 두 글자('필터')도 누르는 폭이 44 를 넘는다
    this.strong = false,
    this.minHeight = 44,
  });

  final String text;
  final VoidCallback? onTap;
  final double size;
  final double line;
  final EdgeInsets padding;

  /// 켜져 있음을 보인다 — 글자색을 진하게, 한 단계 굵게.
  final bool strong;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: padding,
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: KeepText(
                text,
                style: AtlasType.text(
                  size,
                  line,
                  tabular: true,
                  weight: strong ? FontWeight.w500 : FontWeight.w400,
                  color: strong ? c.ink : c.sub,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 테두리만 있는 작은 버튼('지도 앱에서 열기', '나란히 보기'). 보이는 높이는 38 이고 누르는 자리는 44 다.
class OutlineTap extends StatelessWidget {
  const OutlineTap(this.text, {super.key, required this.onTap, this.onLongPress});
  final String text;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  /// 테두리 위아래로 더 눌리는 자리. 버튼 옆의 여백은 이만큼 빼고 준다.
  static const reach = 3.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Reach(
      reach,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: c.edge),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          excludeFromSemantics: true,
          onTap: onTap,
          onLongPress: onLongPress,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 38),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: KeepText(text, style: AtlasType.text(13, 18, color: c.ink)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 글과 그 옆의 버튼. 위아래 여백은 12 로 보이고, 버튼은 그 여백 쪽으로 조금 더 눌린다.
/// [below] 면 버튼을 글 아래에 둔다.
class NoteRow extends StatelessWidget {
  const NoteRow({super.key, required this.child, this.button, this.below = false});
  final Widget child;
  final OutlineTap? button;
  final bool below;

  static const _gap = 12.0;
  static const _near = _gap - OutlineTap.reach;

  @override
  Widget build(BuildContext context) {
    final button = this.button;
    if (button == null) return Padding(padding: const EdgeInsets.symmetric(vertical: _gap), child: child);
    if (below) {
      return Padding(
        padding: const EdgeInsets.only(top: _gap, bottom: _near),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [child, const SizedBox(height: _near), button],
        ),
      );
    }
    return Row(
      children: [
        Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: _gap), child: child)),
        Padding(padding: const EdgeInsets.fromLTRB(_gap, _near, 0, _near), child: button),
      ],
    );
  }
}

/// 뒤집힌 큰 버튼('6량 보기', '시작하기').
class SolidTap extends StatelessWidget {
  const SolidTap(this.text, {super.key, required this.onTap, this.size = 15});
  final String text;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      child: Material(
        color: onTap == null ? c.track : c.ink,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          highlightColor: c.onInk.withValues(alpha: 0.12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: KeepText(
                  text,
                  textAlign: TextAlign.center,
                  style: AtlasType.text(size, size * 1.45,
                      tabular: true, weight: FontWeight.w500, color: onTap == null ? c.faint : c.onInk),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 절 제목. 표나 목록이 바로 이어지고, 그 시작 선([RuledBox])은 표가 긋는다.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.top = 28, this.side, this.onSide});
  final String text;
  final double top;

  /// 제목 오른쪽 끝에 놓는 개수나 단추 이름.
  final String? side;

  /// 있으면 [side] 가 단추다. 손가락이 닿는 자리는 제목 위아래 여백까지다.
  final VoidCallback? onSide;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final title = Padding(
      padding: EdgeInsets.only(top: top, bottom: 8),
      child: Semantics(header: true, child: KeepText(text, style: AtlasType.name(17, 24, color: c.ink))),
    );
    if (side == null) return title;
    final label = Padding(
      padding: EdgeInsets.fromLTRB(16, top, 0, 8),
      child:
          Text(side!, style: AtlasType.text(13, 18, tabular: true, color: onSide == null ? c.faint : c.sub)),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: title),
        if (onSide == null) label else Semantics(button: true, child: InkWell(onTap: onSide, child: label)),
      ],
    );
  }
}

/// 표와 목록의 시작 선(1px).
class RuledBox extends StatelessWidget {
  const RuledBox({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: context.colors.rule))),
        child: Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      );
}

/// 아래에 가는 선을 그은 줄. [strong] 이면 굵은 선(표 안에서 묶음이 바뀔 때).
class LineBelow extends StatelessWidget {
  const LineBelow({super.key, required this.child, this.strong = false});
  final Widget child;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: strong ? c.rule : c.hairline))),
      child: Padding(padding: const EdgeInsets.only(bottom: 1), child: child),
    );
  }
}

/// 묶음 머리 위의 선. 목록 오른쪽에 색인이 있으면 [right] 앞에서 끝내서 색인 글자에 닿지 않게 한다.
class LineAbove extends StatelessWidget {
  const LineAbove({super.key, required this.child, this.right = 0, this.strong = false});
  final Widget child;
  final double right;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Padding(padding: const EdgeInsets.only(top: 1), child: child),
        Positioned(
          top: 0,
          left: 0,
          right: right,
          height: 1,
          child: ColoredBox(color: strong ? c.rule : c.hairline),
        ),
      ],
    );
  }
}

/// 목록이 비었거나 읽지 못했을 때의 한 줄. 필요하면 할 수 있는 일을 단추로 붙인다.
class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text,
      {super.key, this.action, this.onAction, this.padding = const EdgeInsets.all(20)});
  final String text;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final button = action == null || onAction == null ? null : OutlineTap(action!, onTap: onAction!);
    return Padding(
      padding: button == null ? padding : padding - const EdgeInsets.only(bottom: OutlineTap.reach),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          KeepText(text, style: AtlasType.text(15, 22, color: context.colors.sub)),
          if (button != null) ...[const SizedBox(height: 12 - OutlineTap.reach), button],
        ],
      ),
    );
  }
}

/// 켜고 끄는 스위치(48×28). 누르는 높이는 44 다.
class AtlasSwitch extends StatelessWidget {
  const AtlasSwitch({super.key, required this.value, required this.onChanged, required this.label});
  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  /// 스위치 위아래로 더 눌리는 자리. 둘레의 여백은 이만큼 빼고 준다.
  static const reach = 8.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      toggled: value,
      label: label,
      onTap: () => onChanged(!value),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: reach),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: 48,
            height: 28,
            padding: const EdgeInsets.all(3),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            decoration: BoxDecoration(
              color: value ? c.ink : c.track,
              borderRadius: BorderRadius.circular(14),
            ),
            child: SizedBox.square(
              dimension: 22,
              child: DecoratedBox(decoration: BoxDecoration(color: c.bg, shape: BoxShape.circle)),
            ),
          ),
        ),
      ),
    );
  }
}

/// 나란히 붙은 칸에서 하나를 고른다(설정). 고른 칸은 뒤집고, 고르지 않은 칸끼리 맞닿은 자리에만 선을 긋는다.
/// 보이는 높이는 34 이고 누르는 자리는 44 다.
class Segments<T> extends StatelessWidget {
  const Segments({super.key, required this.items, required this.value, required this.onChanged});
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;

  /// 테두리 위아래로 더 눌리는 자리. 둘레의 여백은 이만큼 빼고 준다.
  static const reach = 5.0;
  static const _round = Radius.circular(6);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final selected = items.indexWhere((e) => e.$1 == value);

    Widget segment(int i) {
      final (key, name) = items[i];
      final first = i == 0, last = i == items.length - 1;
      final ends = BorderRadius.horizontal(
        left: first ? _round : Radius.zero,
        right: last ? _round : Radius.zero,
      );
      return _Reach(
        reach,
        selected: i == selected,
        onTap: () => onChanged(key),
        child: InkWell(
          excludeFromSemantics: true,
          borderRadius: ends,
          onTap: () => onChanged(key),
          child: Container(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 34),
            padding: EdgeInsets.fromLTRB(first ? 11 : 10, 4, last ? 11 : 10, 4),
            decoration: BoxDecoration(
              color: i == selected ? c.ink : null,
              borderRadius: i == selected ? ends : null,
              border: !first && i != selected && i - 1 != selected
                  ? Border(left: BorderSide(color: c.ink))
                  : null,
            ),
            child: Center(
              widthFactor: 1,
              child: KeepText(
                name,
                textAlign: TextAlign.center,
                style: AtlasType.text(
                  13,
                  18,
                  weight: i == selected ? FontWeight.w500 : FontWeight.w400,
                  color: i == selected ? c.onInk : c.ink,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        IntrinsicHeight(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, (_, name)) in items.indexed)
                Flexible(flex: 4 + name.length, child: segment(i)), // 좁은 화면에서 긴 이름에 자리를 더 준다
            ],
          ),
        ),
        Positioned.fill(
          top: reach,
          bottom: reach,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: RoundedRectangleBorder(
                  borderRadius: const BorderRadius.all(_round),
                  side: BorderSide(color: c.ink),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 제목, 버튼 둘짜리 확인 창. 지우기처럼 되돌릴 수 없는 일에만 쓴다.
Future<bool> confirm(BuildContext context, {required String title, required String action}) async {
  final cancel = Msg.cancel.of(context.phrasesRead.lang);
  final ok = await showDialog<bool>(
    context: context,
    barrierColor: AppTheme.dialogScrim,
    builder: (ctx) {
      final c = ctx.colors;
      return Dialog(
        backgroundColor: c.bg,
        elevation: 0,
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 420), // 첫 실행 언어 창과 같은 폭
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KeepText(title, style: AtlasType.name(17, 24, color: c.ink)),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextTap(cancel,
                      onTap: () => Navigator.pop(ctx, false),
                      padding: const EdgeInsets.symmetric(horizontal: 16)),
                  const SizedBox(width: 8),
                  SolidTap(action, onTap: () => Navigator.pop(ctx, true)),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return ok ?? false;
}

/// 아래에 잠깐 뜨는 알림. 넓은 화면에서도 글과 같은 폭에 놓는다.
void notify(BuildContext context, String text, {String? action, VoidCallback? onAction}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        width: WideBox.isWide(context) ? WideBox.reading - 30 : null, // 전화기에서 좌우로 비우는 15 만큼 뺀다
        content: KeepText(text),
        duration: const Duration(seconds: 3),
        // 단추가 있으면 Flutter 는 누를 때까지 남겨 둔다. 화면을 읽어 주는 기능을 켰을 때만 그렇게 한다
        persist: action != null && MediaQuery.accessibleNavigationOf(context),
        action:
            action == null || onAction == null ? null : SnackBarAction(label: action, onPressed: onAction),
      ),
    );
}
