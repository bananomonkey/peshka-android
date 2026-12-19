import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../checkers_position.dart';

/// Logical 8x8 board preview (white at the bottom) with optional move arrow
/// and tap handling for the offline game.
class BoardView extends StatelessWidget {
  const BoardView({
    super.key,
    required this.cells,
    this.path = const <int>[],
    this.onCellTap,
    this.selected,
    this.targets = const <int>[],
  });

  final List<String> cells;
  final List<int> path;
  final ValueChanged<int>? onCellTap;

  /// Selected cell index (row*8+col) and possible destination indices.
  final int? selected;
  final List<int> targets;

  @override
  Widget build(BuildContext context) {
    final safeCells = cells.length == 64
        ? cells
        : CheckersPosition.emptyBoard();
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = math.min(constraints.maxWidth, constraints.maxHeight);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: onCellTap == null
                ? null
                : (details) {
                    if (side <= 0) return;
                    final col = (details.localPosition.dx / side * 8)
                        .floor()
                        .clamp(0, 7);
                    final row = (details.localPosition.dy / side * 8)
                        .floor()
                        .clamp(0, 7);
                    if (CheckersPosition.playable(row, col)) {
                      onCellTap!(row * 8 + col);
                    }
                  },
            child: SizedBox.square(
              dimension: side,
              child: CustomPaint(
                painter: _BoardPainter(
                  cells: safeCells,
                  path: path,
                  selected: selected,
                  targets: targets,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.cells,
    required this.path,
    this.selected,
    this.targets = const <int>[],
  });

  final List<String> cells;
  final List<int> path;
  final int? selected;
  final List<int> targets;

  static const Color _lightSquare = Color(0xFFE8D8BB);
  static const Color _darkSquare = Color(0xFF6B4A32);
  static const Color _arrowColor = Color(0xFFFFC857);

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    if (side <= 0) return;
    final cell = side / 8.0;

    final squarePaint = Paint();
    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        final dark = CheckersPosition.playable(row, col);
        squarePaint.color = dark ? _darkSquare : _lightSquare;
        canvas.drawRect(
          Rect.fromLTWH(col * cell, row * cell, cell + 0.5, cell + 0.5),
          squarePaint,
        );
      }
    }

    // Subtle inner shading on dark squares so the grid reads on any screen.
    final tintPaint = Paint()..color = const Color(0x12000000);
    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        if (CheckersPosition.playable(row, col)) {
          canvas.drawRect(
            Rect.fromLTWH(col * cell, row * cell, cell, cell),
            tintPaint,
          );
        }
      }
    }

    // Grid lines.
    final gridPaint = Paint()
      ..color = const Color(0x26000000)
      ..strokeWidth = math.max(1.0, cell * 0.015);
    for (var i = 1; i < 8; i++) {
      final d = i * cell;
      canvas.drawLine(Offset(d, 0), Offset(d, side), gridPaint);
      canvas.drawLine(Offset(0, d), Offset(side, d), gridPaint);
    }

    // Selection / legal destination hints for the offline board.
    if (selected != null && selected! >= 0 && selected! < 64) {
      final sr = selected! ~/ 8;
      final sc = selected! % 8;
      canvas.drawRect(
        Rect.fromLTWH(sc * cell, sr * cell, cell, cell),
        Paint()..color = const Color(0x66FFC857),
      );
      canvas.drawRect(
        Rect.fromLTWH(sc * cell, sr * cell, cell, cell),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.0, cell * 0.06)
          ..color = const Color(0xFFFFE08A),
      );
    }
    for (final target in targets) {
      if (target < 0 || target >= 64) continue;
      final tr = target ~/ 8;
      final tc = target % 8;
      canvas.drawCircle(
        Offset((tc + 0.5) * cell, (tr + 0.5) * cell),
        cell * 0.16,
        Paint()..color = const Color(0xAA63D69B),
      );
      canvas.drawCircle(
        Offset((tc + 0.5) * cell, (tr + 0.5) * cell),
        cell * 0.30,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, cell * 0.04)
          ..color = const Color(0xDD63D69B),
      );
    }

    // Pieces.
    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        if (!CheckersPosition.playable(row, col)) continue;
        final code = cells[row * 8 + col];
        if (!CheckersPosition.isPiece(code)) continue;
        final center = Offset((col + 0.5) * cell, (row + 0.5) * cell);
        _drawPiece(canvas, center, cell, code);
      }
    }

    // Recommended path arrow.
    if (path.length >= 2) {
      _drawArrow(canvas, cell);
    }

    // Frame and small coordinate labels.
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0xFF2E2117)
      ..strokeWidth = math.max(2.0, cell * 0.055);
    canvas.drawRect(
      Rect.fromLTWH(
        borderPaint.strokeWidth / 2,
        borderPaint.strokeWidth / 2,
        side - borderPaint.strokeWidth,
        side - borderPaint.strokeWidth,
      ),
      borderPaint,
    );
    _drawCoordinates(canvas, cell);
  }

  void _drawPiece(Canvas canvas, Offset center, double cell, String code) {
    final radius = cell * 0.37;
    final isWhite = CheckersPosition.isWhitePiece(code);
    final isKing = CheckersPosition.isKing(code);

    // Drop shadow.
    canvas.drawCircle(
      center + Offset(0, radius * 0.12),
      radius * 1.02,
      Paint()..color = const Color(0x55000000),
    );

    final circleRect = Rect.fromCircle(center: center, radius: radius);
    final Paint body = Paint();
    if (isWhite) {
      body.shader = const RadialGradient(
        center: Alignment(-0.35, -0.4),
        radius: 0.95,
        colors: [Color(0xFFFFFCF4), Color(0xFFD9C8AA), Color(0xFFB8A281)],
        stops: [0.0, 0.65, 1.0],
      ).createShader(circleRect);
    } else {
      body.shader = const RadialGradient(
        center: Alignment(-0.35, -0.4),
        radius: 0.95,
        colors: [Color(0xFF636672), Color(0xFF2A2B32), Color(0xFF0D0E12)],
        stops: [0.0, 0.55, 1.0],
      ).createShader(circleRect);
    }
    canvas.drawCircle(center, radius, body);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.035
        ..color = isWhite ? const Color(0xFF7D6B52) : const Color(0xFF020203),
    );
    canvas.drawCircle(
      center,
      radius * 0.70,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.022
        ..color = isWhite ? const Color(0x556F5B43) : const Color(0x44FFFFFF),
    );

    if (isKing) {
      _drawCrown(canvas, center, cell);
    }
  }

  void _drawCrown(Canvas canvas, Offset center, double cell) {
    final w = cell * 0.36;
    final h = cell * 0.28;
    final cx = center.dx;
    final cy = center.dy - cell * 0.01;
    final crown = Path()
      ..moveTo(cx - w / 2, cy + h / 2)
      ..lineTo(cx - w / 2, cy - h * 0.36)
      ..lineTo(cx - w * 0.22, cy + h * 0.06)
      ..lineTo(cx, cy - h * 0.62)
      ..lineTo(cx + w * 0.22, cy + h * 0.06)
      ..lineTo(cx + w / 2, cy - h * 0.36)
      ..lineTo(cx + w / 2, cy + h / 2)
      ..close();
    canvas.drawPath(crown, Paint()..color = const Color(0xFFF6B93B));
    canvas.drawPath(
      crown,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = cell * 0.032
        ..color = const Color(0xFF6A4A08),
    );
    // Base bar.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy + h * 0.52),
          width: w * 0.98,
          height: cell * 0.055,
        ),
        Radius.circular(cell * 0.025),
      ),
      Paint()..color = const Color(0xFF6A4A08),
    );
    // Three crown jewels.
    final jewel = Paint()..color = const Color(0xFFB71C1C);
    for (final dx in [-w / 2, 0.0, w / 2]) {
      canvas.drawCircle(
        Offset(cx + dx, cy + (dx == 0 ? -h * 0.52 : -h * 0.28)),
        cell * 0.028,
        jewel,
      );
    }
  }

  void _drawArrow(Canvas canvas, double cell) {
    final points = <Offset>[];
    for (final sq in path) {
      if (sq < 0 || sq > 31) continue;
      final (row, col) = CheckersPosition.sqToRowCol(sq);
      points.add(Offset((col + 0.5) * cell, (row + 0.5) * cell));
    }
    if (points.length < 2) return;
    final end = points.last;
    final prev = points[points.length - 2];
    final delta = end - prev;
    final len = delta.distance;
    if (len < 0.01) return;
    final dir = delta / len;
    final normal = Offset(-dir.dy, dir.dx);
    final headLen = math.max(cell * 0.26, 6.0);
    final headHalf = math.max(cell * 0.18, 5.0);
    final baseCenter = end - dir * headLen;
    final tip = end + dir * cell * 0.08;

    final path2d = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length - 1; i++) {
      path2d.lineTo(points[i].dx, points[i].dy);
    }
    path2d.lineTo(baseCenter.dx, baseCenter.dy);

    void drawStroke(Color color, double width) {
      canvas.drawPath(
        path2d,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = width
          ..color = color,
      );
    }

    void drawHead(Color color, double grow) {
      final p = Path()
        ..moveTo(tip.dx + dir.dx * grow, tip.dy + dir.dy * grow)
        ..lineTo(
          baseCenter.dx + normal.dx * (headHalf + grow),
          baseCenter.dy + normal.dy * (headHalf + grow),
        )
        ..lineTo(
          baseCenter.dx - normal.dx * (headHalf + grow),
          baseCenter.dy - normal.dy * (headHalf + grow),
        )
        ..close();
      canvas.drawPath(p, Paint()..color = color);
    }

    final outline = cell * 0.16;
    final stroke = math.max(cell * 0.10, 3.0);
    drawStroke(const Color(0x99000000), outline);
    drawHead(const Color(0x99000000), cell * 0.04);
    drawStroke(_arrowColor, stroke);
    drawHead(_arrowColor, 0);
  }

  void _drawCoordinates(Canvas canvas, double cell) {
    if (cell < 24) return;
    for (var col = 0; col < 8; col++) {
      final painter = TextPainter(
        text: TextSpan(
          text: String.fromCharCode('a'.codeUnitAt(0) + col),
          style: TextStyle(
            color: CheckersPosition.playable(7, col)
                ? const Color(0x88FFFFFF)
                : const Color(0x99000000),
            fontSize: cell * 0.20,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(col * cell + cell * 0.06, 7 * cell + cell * 0.74),
      );
    }
    for (var row = 0; row < 8; row++) {
      final painter = TextPainter(
        text: TextSpan(
          text: '${8 - row}',
          style: TextStyle(
            color: CheckersPosition.playable(row, 0)
                ? const Color(0x88FFFFFF)
                : const Color(0x99000000),
            fontSize: cell * 0.20,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, Offset(cell * 0.06, row * cell + cell * 0.04));
    }
  }

  @override
  bool shouldRepaint(covariant _BoardPainter oldDelegate) =>
      oldDelegate.cells != cells ||
      oldDelegate.path != path ||
      oldDelegate.selected != selected ||
      oldDelegate.targets != targets;
}

