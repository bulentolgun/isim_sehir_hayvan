import 'dart:math';

import 'package:flutter/material.dart';

import 'crystal_flow_game.dart';

const crystalBackground = Color(0xFFECF8FF);
const crystalPanel = Colors.white;
const crystalBorder = Color(0xFFB8D1E2);
const crystalMint = Color(0xFF096C61);
const crystalText = Color(0xFF172C47);
const crystalMuted = Color(0xFF4E657C);

const crystalColors = [
  Color(0xFF23C0A0),
  Color(0xFFF59A3B),
  Color(0xFF518AEE),
  Color(0xFF9A70E9),
  Color(0xFFA1CC45),
];

typedef CrystalTile = ({int x, int y, CrystalShape shape});

class CrystalMosaic extends CustomPainter {
  CrystalMosaic({
    required this.columns,
    required this.rows,
    required this.tiles,
    this.ghost = const [],
    this.ghostColor = crystalMint,
    this.flashRows = const [],
    this.flash,
    this.showGrid = true,
  }) : super(repaint: flash);

  final int columns;
  final int rows;
  final List<CrystalTile> tiles;
  final List<CrystalCell> ghost;
  final Color ghostColor;
  final List<int> flashRows;
  final Animation<double>? flash;
  final bool showGrid;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final edge = min(size.width / columns, size.height / rows);
    final origin = Offset(
        (size.width - columns * edge) / 2, (size.height - rows * edge) / 2);
    final paint = Paint();
    Rect cellRect(int x, int y) =>
        Rect.fromLTWH(origin.dx + x * edge, origin.dy + y * edge, edge, edge);

    if (showGrid) {
      paint.color = const Color(0xFFF7FCFF);
      canvas.drawRect(
          Rect.fromLTWH(origin.dx, origin.dy, columns * edge, rows * edge),
          paint);
      paint.color = const Color(0xFFBED8E6);
      paint.strokeWidth = 1;
      for (var x = 1; x < columns; x++) {
        canvas.drawLine(origin + Offset(x * edge, 0),
            origin + Offset(x * edge, rows * edge), paint);
      }
      for (var y = 1; y < rows; y++) {
        canvas.drawLine(origin + Offset(0, y * edge),
            origin + Offset(columns * edge, y * edge), paint);
      }
    }

    for (final cell in ghost) {
      final outline = RRect.fromRectAndRadius(
          cellRect(cell.x, cell.y).deflate(edge * .14),
          Radius.circular(edge * .18));
      paint.color = ghostColor.withValues(alpha: .16);
      canvas.drawRRect(outline, paint);
      paint
        ..color = Color.lerp(ghostColor, crystalText, .4)!
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      canvas.drawRRect(outline, paint);
      paint.style = PaintingStyle.fill;
    }

    for (final tile in tiles) {
      final color = crystalColors[tile.shape.index];
      final rect = cellRect(tile.x, tile.y).deflate(edge * .045);
      final gem = RRect.fromRectAndRadius(rect, Radius.circular(edge * .18));
      final shade = Color.lerp(color, crystalText, .42)!;
      paint.color = Colors.white;
      paint.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(color, Colors.white, .28)!,
          color,
          Color.lerp(color, shade, .6)!
        ],
      ).createShader(rect);
      canvas.drawRRect(gem, paint);
      paint.shader = null;
      paint
        ..color = shade
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke;
      canvas.drawRRect(gem, paint);
      paint.style = PaintingStyle.fill;

      final facet = Path()
        ..moveTo(rect.left + rect.width * .16, rect.top + rect.height * .2)
        ..lineTo(rect.right - rect.width * .18, rect.top + rect.height * .2)
        ..lineTo(rect.left + rect.width * .54, rect.top + rect.height * .54)
        ..lineTo(rect.left + rect.width * .16, rect.bottom - rect.height * .18)
        ..close();
      paint.color = Colors.white.withValues(alpha: .24);
      canvas.drawPath(facet, paint);
    }

    final amount = 1 - (flash?.value ?? 1);
    if (amount > 0) {
      paint.color = Colors.white;
      for (final row in flashRows) {
        final band = Rect.fromLTWH(
            origin.dx, origin.dy + row * edge, columns * edge, edge);
        paint.shader = LinearGradient(colors: [
          Colors.transparent,
          const Color(0xFF41D5B2).withValues(alpha: .64 * amount),
          Colors.white.withValues(alpha: .86 * amount),
          Colors.transparent,
        ]).createShader(band);
        canvas.drawRect(band, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CrystalMosaic oldDelegate) => true;
}

class CrystalBackdrop extends CustomPainter {
  const CrystalBackdrop();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final paint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(.7, -.66),
        radius: .94,
        colors: [Color(0xFFD7F7ED), crystalBackground, Color(0xFFFFFFFF)],
      ).createShader(bounds);
    canvas.drawRect(bounds, paint);
    paint.shader = null;

    final center = Offset(size.width * .84, size.height * .21);
    paint.style = PaintingStyle.stroke;
    for (var i = 0; i < 5; i++) {
      paint.color = const Color(0xFF51AAB1).withValues(alpha: .18 - i * .025);
      canvas.drawCircle(center, 76 + i * 34, paint);
    }
    paint.style = PaintingStyle.fill;

    final random = Random(87);
    for (var i = 0; i < 68; i++) {
      final center = Offset(
          random.nextDouble() * size.width, random.nextDouble() * size.height);
      final radius = .4 + random.nextDouble() * 1.2;
      paint.color = const Color(0xFF4A97B4)
          .withValues(alpha: .10 + random.nextDouble() * .18);
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CrystalBackdrop oldDelegate) => false;
}
