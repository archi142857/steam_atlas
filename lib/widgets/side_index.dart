import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/type.dart';

/// 목록 오른쪽의 세로 색인 — 사전의 글자, 연표의 연도.
///
/// 누르거나 위아래로 끌면 그 자리로 간다. 항목이 없는 칸([present] 에 없는 것)은 흐리게 두고, 누르면 바로 다음
/// 칸으로 간다. 지금 자리는 놋쇠색이다. 화면 읽기 도구는 목록의 머리글로 옮겨 다니므로 여기는 읽지 않는다.
class SideIndex extends StatefulWidget {
  const SideIndex({
    super.key,
    required this.labels,
    required this.present,
    required this.current,
    required this.onPick,
    this.letterSize = 11,
    this.letterLine = 13,
    this.margin = 10,
    this.width = 18,
    this.right = 6,
  });

  final List<String> labels;
  final Set<String> present;
  final ValueNotifier<String?> current;
  final ValueChanged<String> onPick;
  final double letterSize;
  final double letterLine;

  /// 위아래 여백.
  final double margin;

  /// 글자 칸의 폭과 오른쪽 여백. 손가락이 닿는 폭은 늘 36 이다.
  final double width;
  final double right;

  static const touchWidth = 36.0;

  /// [i] 번 칸을 눌렀을 때 갈 칸 — 비어 있으면 다음에 있는 칸, 뒤에 없으면 앞의 칸.
  static String? nearest(List<String> labels, Set<String> present, int i) {
    for (var k = i; k < labels.length; k++) {
      if (present.contains(labels[k])) return labels[k];
    }
    for (var k = i - 1; k >= 0; k--) {
      if (present.contains(labels[k])) return labels[k];
    }
    return null;
  }

  @override
  State<SideIndex> createState() => _SideIndexState();
}

class _SideIndexState extends State<SideIndex> {
  /// 끄는 동안 마지막으로 간 칸. 같은 칸 안에서 움직일 때는 다시 부르지 않는다.
  String? _picked;

  void _pick(double y, double height, {bool first = false}) {
    if (first) _picked = null;
    final last = widget.labels.length - 1;
    final span = height - widget.margin * 2 - widget.letterLine;
    if (last < 1 || span <= 0) return;
    final i = ((y - widget.margin - widget.letterLine / 2) / span * last).round().clamp(0, last);
    final label = SideIndex.nearest(widget.labels, widget.present, i);
    if (label == null || label == _picked) return;
    _picked = label;
    widget.onPick(label);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final SideIndex(:labels, :present, :letterSize, :letterLine, :margin, :width, :right) = widget;
    return ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: LayoutBuilder(
          builder: (context, box) {
            final height = box.maxHeight;
            final room = math.max(0.0, height - margin * 2);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _pick(d.localPosition.dy, height, first: true),
              onVerticalDragStart: (d) => _pick(d.localPosition.dy, height),
              onVerticalDragUpdate: (d) => _pick(d.localPosition.dy, height),
              child: Container(
                width: math.max(SideIndex.touchWidth, width + right),
                height: height,
                padding: EdgeInsets.only(top: margin, bottom: margin, right: right),
                alignment: Alignment.centerRight,
                // 자판이 올라와 자리가 모자라면 통째로 줄인다
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: width,
                    height: math.max(room, labels.length * letterLine),
                    child: ValueListenableBuilder(
                      valueListenable: widget.current,
                      builder: (context, now, _) => Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (final l in labels)
                            Text(
                              l,
                              style: AtlasType.text(
                                letterSize,
                                letterLine,
                                tabular: true,
                                weight: l == now ? FontWeight.w700 : FontWeight.w400,
                                color: l == now ? c.brass : (present.contains(l) ? c.faint : c.ghost),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
