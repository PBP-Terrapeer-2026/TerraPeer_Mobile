import 'package:flutter/material.dart';

/// Illustrated potted plant avatar used in the horizontal plant selector
/// on the New / Edit journal entry form.
class JournalPlantAvatar extends StatelessWidget {
  final String plantName;
  final String speciesName;
  final int index;
  final double size;

  const JournalPlantAvatar({
    super.key,
    required this.plantName,
    this.speciesName = '',
    this.index = 0,
    this.size = 54,
  });

  static const _backdrops = [
    Color(0xFFF3E8D2),
    Color(0xFFF7E2D9),
    Color(0xFFF2DDF0),
    Color(0xFFDCEBE2),
  ];

  _PlantKind _resolveKind() {
    final text = '$plantName $speciesName'.toLowerCase();
    if (text.contains('tomato') ||
        text.contains('tomat') ||
        text.contains('solanum')) {
      return _PlantKind.tomato;
    }
    if (text.contains('chili') ||
        text.contains('pepper') ||
        text.contains('cabai') ||
        text.contains('capsicum')) {
      return _PlantKind.chili;
    }
    if (text.contains('rose') ||
        text.contains('flower') ||
        text.contains('sunflower') ||
        text.contains('orchid') ||
        text.contains('hibiscus')) {
      return _PlantKind.flowering;
    }
    return _PlantKind.herb;
  }

  @override
  Widget build(BuildContext context) {
    final kind = _resolveKind();
    final backdrop =
        _backdrops[(plantName.hashCode.abs() + index) % _backdrops.length];

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: backdrop, shape: BoxShape.circle),
      child: CustomPaint(painter: _PottedPlantPainter(kind: kind)),
    );
  }
}

enum _PlantKind { chili, tomato, herb, flowering }

class _PottedPlantPainter extends CustomPainter {
  final _PlantKind kind;

  const _PottedPlantPainter({required this.kind});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final potPaint = Paint()..color = const Color(0xFFB56E4B);
    final rimPaint = Paint()..color = const Color(0xFF9F5B3B);
    final stemPaint = Paint()
      ..color = const Color(0xFF24543F)
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final leafPaint = Paint()..color = const Color(0xFF2E6F4E);
    final lightLeafPaint = Paint()..color = const Color(0xFF5F9A69);

    // Pot body (trapezoid)
    final potPath = Path()
      ..moveTo(w * 0.34, h * 0.68)
      ..lineTo(w * 0.66, h * 0.68)
      ..lineTo(w * 0.61, h * 0.87)
      ..lineTo(w * 0.39, h * 0.87)
      ..close();
    canvas.drawPath(potPath, potPaint);

    // Pot rim
    final rimRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.31, h * 0.63, w * 0.38, h * 0.065),
      Radius.circular(w * 0.025),
    );
    canvas.drawRRect(rimRect, rimPaint);

    // Main stem
    final stemPath = Path()
      ..moveTo(w * 0.50, h * 0.63)
      ..quadraticBezierTo(w * 0.49, h * 0.45, w * 0.50, h * 0.25);
    canvas.drawPath(stemPath, stemPaint);

    // Side branches
    canvas.drawLine(
      Offset(w * 0.50, h * 0.50),
      Offset(w * 0.34, h * 0.38),
      stemPaint..strokeWidth = w * 0.032,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.45),
      Offset(w * 0.66, h * 0.34),
      stemPaint,
    );

    // Leaves
    _drawLeaf(canvas, Offset(w * 0.34, h * 0.38), -0.6, w * 0.13, leafPaint);
    _drawLeaf(canvas, Offset(w * 0.66, h * 0.34), 0.6, w * 0.13, leafPaint);
    _drawLeaf(
      canvas,
      Offset(w * 0.50, h * 0.23),
      0.0,
      w * 0.12,
      lightLeafPaint,
    );
    _drawLeaf(
      canvas,
      Offset(w * 0.41, h * 0.52),
      -0.8,
      w * 0.10,
      lightLeafPaint,
    );
    _drawLeaf(
      canvas,
      Offset(w * 0.60, h * 0.50),
      0.8,
      w * 0.10,
      lightLeafPaint,
    );

    switch (kind) {
      case _PlantKind.tomato:
        final fruitPaint = Paint()..color = const Color(0xFFD64531);
        canvas.drawCircle(Offset(w * 0.38, h * 0.44), w * 0.055, fruitPaint);
        canvas.drawCircle(Offset(w * 0.61, h * 0.41), w * 0.05, fruitPaint);
      case _PlantKind.chili:
        final chiliPaint = Paint()..color = const Color(0xFFC83728);
        _drawChili(canvas, Offset(w * 0.39, h * 0.43), w * 0.09, chiliPaint);
        _drawChili(canvas, Offset(w * 0.59, h * 0.39), w * 0.085, chiliPaint);
      case _PlantKind.flowering:
        final petalPaint = Paint()..color = const Color(0xFFE7B64A);
        final centerPaint = Paint()..color = const Color(0xFFA9513A);
        _drawFlower(
          canvas,
          Offset(w * 0.35, h * 0.33),
          w * 0.055,
          petalPaint,
          centerPaint,
        );
        _drawFlower(
          canvas,
          Offset(w * 0.64, h * 0.30),
          w * 0.05,
          petalPaint,
          centerPaint,
        );
      case _PlantKind.herb:
        _drawLeaf(
          canvas,
          Offset(w * 0.44, h * 0.31),
          -0.35,
          w * 0.11,
          leafPaint,
        );
        _drawLeaf(
          canvas,
          Offset(w * 0.57, h * 0.31),
          0.35,
          w * 0.11,
          leafPaint,
        );
    }
  }

  void _drawLeaf(
    Canvas canvas,
    Offset center,
    double angle,
    double radius,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: radius * 1.45,
        height: radius * 0.8,
      ),
      paint,
    );
    canvas.restore();
  }

  void _drawChili(Canvas canvas, Offset top, double length, Paint paint) {
    final path = Path()
      ..moveTo(top.dx, top.dy)
      ..quadraticBezierTo(
        top.dx + length * 0.45,
        top.dy + length * 0.5,
        top.dx - length * 0.1,
        top.dy + length,
      )
      ..quadraticBezierTo(
        top.dx - length * 0.35,
        top.dy + length * 0.45,
        top.dx,
        top.dy,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  void _drawFlower(
    Canvas canvas,
    Offset center,
    double radius,
    Paint petalPaint,
    Paint centerPaint,
  ) {
    for (var i = 0; i < 4; i++) {
      final dx = (i.isEven ? 1 : -1) * radius * 0.45;
      final dy = (i < 2 ? 1 : -1) * radius * 0.45;
      canvas.drawCircle(center.translate(dx, dy), radius * 0.55, petalPaint);
    }
    canvas.drawCircle(center, radius * 0.42, centerPaint);
  }

  @override
  bool shouldRepaint(covariant _PottedPlantPainter oldDelegate) =>
      oldDelegate.kind != kind;
}
