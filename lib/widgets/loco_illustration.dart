import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../core/illustrations.dart';
import '../state/app_state.dart';

/// 음영 삽화(항목 화면). 폭을 꽉 채우고 높이는 viewBox 비율을 따른다.
/// 그려지는 폭에 맞는 크기 판(기본 / `.m`)을 고른다.
class ShadedIllustration extends StatelessWidget {
  const ShadedIllustration(
      {super.key, required this.id, required this.variant, required this.semanticsLabel});

  final String id;
  final IllustrationVariant variant;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final index = context.select<AppState, IllustrationIndex>((a) => a.illustrations);
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final path = IllustrationIndex.assetPath(
          id,
          IllustrationStyle.shaded,
          variant,
          index.sizeFor(IllustrationStyle.shaded, width),
        );
        return FutureBuilder<IllustrationSvg?>(
          future: IllustrationSvg.load(path),
          initialData: IllustrationSvg.peek(path),
          builder: (context, snap) {
            final svg = snap.data;
            if (svg == null) return SizedBox(height: width / 3);
            return SvgPicture.string(
              svg.svg,
              width: width,
              height: width / svg.aspect,
              semanticsLabel: semanticsLabel,
            );
          },
        );
      },
    );
  }
}

/// 목록·연표의 작은 실루엣(`.s`). 주어진 칸에 맞춰 왼쪽 아래에 놓고 [color] 한 색으로 칠한다.
class IllustrationSilhouette extends StatelessWidget {
  const IllustrationSilhouette({
    super.key,
    required this.id,
    required this.variant,
    required this.width,
    required this.height,
    required this.color,
  });

  final String id;
  final IllustrationVariant variant;
  final double width;
  final double height;
  final Color color;

  static String pathOf(String id, IllustrationVariant v) =>
      IllustrationIndex.assetPath(id, IllustrationStyle.silhouette, v, '.s');

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: height,
        // SvgPicture 에 높이를 바로 주면 폭이 그림 비율대로 늘어나 칸을 넘는다
        child: SvgPicture.asset(
          pathOf(id, variant),
          alignment: Alignment.bottomLeft,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
          excludeFromSemantics: true,
        ),
      );
}

/// 비교 화면의 두 실루엣. 두 량 다 삽화가 있으면 같은 축척으로 그려 크기를 견줄 수 있게 한다.
/// [builder] 에 두 그림이 저마다 쓸 폭과 높이를 넘긴다.
class SameScale extends StatelessWidget {
  const SameScale({super.key, required this.paths, required this.box, required this.builder});

  final List<String> paths;

  /// 그림 하나가 쓸 수 있는 칸.
  final Size box;
  final Widget Function(BuildContext context, List<Size> sizes) builder;

  @override
  Widget build(BuildContext context) {
    List<IllustrationSvg>? ready() {
      final all = [for (final p in paths) IllustrationSvg.peek(p)];
      return all.contains(null) ? null : all.cast<IllustrationSvg>();
    }

    return FutureBuilder<List<IllustrationSvg?>>(
      future: Future.wait([for (final p in paths) IllustrationSvg.load(p)]),
      initialData: ready(),
      builder: (context, snap) {
        final svgs = snap.data?.whereType<IllustrationSvg>().toList() ?? const [];
        if (svgs.length != paths.length) return builder(context, [for (final _ in paths) box]);
        // px/mm — 둘 다 칸에 들어가는 가장 큰 축척
        var scale = double.infinity;
        for (final s in svgs) {
          scale = [scale, box.width / s.width, box.height / s.height].reduce((a, b) => a < b ? a : b);
        }
        return builder(context, [for (final s in svgs) Size(s.width * scale, s.height * scale)]);
      },
    );
  }
}
