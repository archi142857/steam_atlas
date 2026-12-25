import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 확정안의 선 아이콘. 24×24 칸의 SVG 경로와 선 굵기를 시안 그대로 옮겼다.
enum AtlasIcons {
  dictionary(
    'M4 5.5A2.5 2.5 0 0 1 6.5 3H20v15H6.5A2.5 2.5 0 0 0 4 20.5z M4 20.5A2.5 2.5 0 0 0 6.5 23H20v-5',
    1.9,
  ),
  timeline('M6 3v18M6 7h9M6 12h13M6 17h7', 1.9),
  map('M9 4L3 6v14l6-2 6 2 6-2V4l-6 2z M9 4v14M15 6v14', 1.9),
  bookmark('M6 3h12v18l-6-4-6 4z', 1.9),
  search('M4 11a7 7 0 1 0 14 0a7 7 0 1 0 -14 0 M20 20l-3.5-3.5', 2),
  settings(
    'M9 12a3 3 0 1 0 6 0a3 3 0 1 0 -6 0 '
    'M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21'
    'a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1'
    'a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.8'
    'l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1'
    'a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9'
    'a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z',
    1.8,
  ),
  back('M15 5l-7 7 7 7', 2),
  chevron('M9 5l7 7-7 7', 2),
  plus('M12 5v14M5 12h14', 2),
  minus('M5 12h14', 2);

  const AtlasIcons(this.d, this.stroke);

  /// SVG 경로.
  final String d;

  /// 24 칸 기준 선 굵기.
  final double stroke;

  static final _paths = <AtlasIcons, Path>{};
  Path get path => _paths.putIfAbsent(this, () => parseSvgPath(d));
}

class AtlasIcon extends StatelessWidget {
  const AtlasIcon(this.icon, {super.key, this.size = 22, this.color, this.filled = false});

  final AtlasIcons icon;
  final double size;
  final Color? color;

  /// 안을 채운다 — 저장한 항목의 책갈피.
  final bool filled;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _IconPainter(icon, color ?? context.colors.ink, filled),
      );
}

class _IconPainter extends CustomPainter {
  const _IconPainter(this.icon, this.color, this.filled);
  final AtlasIcons icon;
  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = icon.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (filled) canvas.drawPath(icon.path, Paint()..color = color);
    canvas.drawPath(icon.path, paint);
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.icon != icon || old.color != color || old.filled != filled;
}

/// 검색창의 '지우기' — 채운 원 위에 바탕색 가위표.
class ClearIcon extends StatelessWidget {
  const ClearIcon({super.key, this.size = 18});
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _ClearPainter(context.colors.clear, context.colors.bg),
      );
}

class _ClearPainter extends CustomPainter {
  const _ClearPainter(this.disc, this.cross);
  final Color disc;
  final Color cross;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawCircle(const Offset(12, 12), 10, Paint()..color = disc);
    final p = Paint()
      ..color = cross
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(8.5, 8.5), const Offset(15.5, 15.5), p)
      ..drawLine(const Offset(15.5, 8.5), const Offset(8.5, 15.5), p);
  }

  @override
  bool shouldRepaint(_ClearPainter old) => old.disc != disc || old.cross != cross;
}

final _token = RegExp(r'[MmLlHhVvAaZz]|-?(?:\d*\.\d+|\d+)');

/// 아이콘에 쓰는 만큼만 읽는 SVG 경로 해석기(M L H V A Z, 대소문자). 호의 깃발은 띄어 쓴 꼴만 받는다.
Path parseSvgPath(String d) {
  final path = Path();
  final tokens = _token.allMatches(d).map((m) => m[0]!).toList();
  var i = 0;
  var x = 0.0, y = 0.0, startX = 0.0, startY = 0.0;
  var cmd = '';
  double next() => double.parse(tokens[i++]);

  while (i < tokens.length) {
    if (RegExp(r'^[A-Za-z]$').hasMatch(tokens[i])) {
      cmd = tokens[i++];
      if (cmd == 'Z' || cmd == 'z') {
        path.close();
        x = startX;
        y = startY;
        continue;
      }
    }
    final rel = cmd == cmd.toLowerCase();
    final ox = rel ? x : 0.0, oy = rel ? y : 0.0;
    switch (cmd.toUpperCase()) {
      case 'M':
        x = ox + next();
        y = oy + next();
        startX = x;
        startY = y;
        path.moveTo(x, y);
        cmd = rel ? 'l' : 'L'; // 이어지는 좌표는 선이다
      case 'L':
        x = ox + next();
        y = oy + next();
        path.lineTo(x, y);
      case 'H':
        x = ox + next();
        path.lineTo(x, y);
      case 'V':
        y = oy + next();
        path.lineTo(x, y);
      case 'A':
        final rx = next(), ry = next(), rotation = next();
        final large = next() != 0, sweep = next() != 0;
        x = ox + next();
        y = oy + next();
        path.arcToPoint(
          Offset(x, y),
          radius: Radius.elliptical(rx, ry),
          rotation: rotation,
          largeArc: large,
          clockwise: sweep,
        );
      default:
        throw FormatException('모르는 경로 명령: $cmd', d);
    }
  }
  return path;
}
