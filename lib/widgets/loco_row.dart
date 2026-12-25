import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/illustrations.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../l10n/strings.dart';
import '../models/locomotive.dart';
import '../state/app_state.dart';
import 'common.dart';
import 'loco_illustration.dart';
import 'whyte_diagram.dart';

/// 목록의 작은 그림. 삽화가 있으면 실루엣을 [ink] 로, 없으면 차륜 도식을 흐린 [faint] 로 그린다.
class LocoThumb extends StatelessWidget {
  const LocoThumb(this.loco, {super.key, this.width = 64, this.height = 24, this.ink, this.faint});

  final Locomotive loco;
  final double width;
  final double height;
  final Color? ink;
  final Color? faint;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final variant = context.select<AppState, IllustrationVariant?>((a) => a.illustrationFor(loco.id));
    if (variant != null) {
      return IllustrationSilhouette(
        id: loco.id,
        variant: variant,
        width: width,
        height: height,
        color: ink ?? c.ink,
      );
    }
    return SizedBox(
      width: width,
      height: height,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.bottomLeft,
        child: WhyteDiagram(
          wheel: loco.wheel,
          tenderAxles: loco.effectiveTenderAxles,
          height: height,
          color: faint ?? c.faint,
          shape: context.read<AppState>().shapeOf(loco),
        ),
      ),
    );
  }
}

/// 이름 아래 한 줄 — 한국어 화면은 영어 이름, 영어 화면은 나라.
String locoSubtitle(BuildContext context, Locomotive l) {
  final lang = context.lang;
  if (lang == Lang.ko && l.nameEn != l.nameKo) return l.nameEn;
  return Phrases(lang)
      .country(context.read<AppState>().repo?.country(l.countryCode), fallback: l.countryCode);
}

/// 제작 연도 하나. 목록과 연표에는 시작 연도만 쓴다.
String locoYear(Locomotive l) => '${l.builtFrom ?? l.builtTo ?? ''}';

/// 사전 목록의 한 줄 — 그림, 이름과 영어 이름, 제작 연도와 차륜 배치.
/// [selected] 면 줄을 뒤집는다(친 글자와 맞는 표제어).
class LocoRow extends StatelessWidget {
  const LocoRow({super.key, required this.loco, required this.onTap, this.selected = false, this.right = 36})
      : left = 20,
        compact = false,
        onRemove = null;

  /// 저장 탭의 줄 — 높이 60, 이름 16. 좌우 여백은 바깥에서 준다. [onRemove] 가 있으면 연도 자리에 '빼기'를 둔다.
  const LocoRow.compact({super.key, required this.loco, required this.onTap, this.onRemove})
      : left = 0,
        right = 0,
        selected = false,
        compact = true;

  final Locomotive loco;
  final VoidCallback onTap;
  final bool selected;
  final double left;

  /// 오른쪽 여백. 색인이 옆에 있으면 36, 없으면 20.
  final double right;
  final bool compact;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ink = selected ? c.onInk : c.ink;
    final faint = selected ? c.onInkSub : c.faint;
    final content = InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: compact ? 60 : 64),
        child: Padding(
          padding: EdgeInsets.fromLTRB(left, compact ? 9 : 11, right, compact ? 9 : 11),
          child: Row(
            children: [
              LocoThumb(loco, ink: ink, faint: faint),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KeepText(
                      loco.nameOf(context.lang),
                      style:
                          compact ? AtlasType.name(16, 22, color: ink) : AtlasType.name(17, 23, color: ink),
                    ),
                    KeepText(locoSubtitle(context, loco), style: AtlasType.text(13, 18, color: faint)),
                  ],
                ),
              ),
              if (onRemove == null) ...[
                const SizedBox(width: 14),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      locoYear(loco),
                      style: AtlasType.text(15, 22, tabular: true, color: selected ? c.onInk : c.sub),
                    ),
                    Text(loco.wheel.whyte, style: AtlasType.text(13, 18, tabular: true, color: faint)),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
    // 누른 표시는 목록을 감싼 InkArea 가 그린다. 뒤집은 줄만 제 바탕이 따로 있다.
    final row = MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: selected ? Material(color: c.ink, child: content) : content,
      ),
    );
    if (onRemove == null) return row;
    return Row(
      children: [
        Expanded(child: row),
        const SizedBox(width: 12),
        OutlineTap(context.t(Msg.remove), onTap: onRemove!),
      ],
    );
  }
}
