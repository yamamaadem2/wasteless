import 'package:flutter/material.dart';

/// Material [Icons.insights] is one vector glyph that includes small decorative
/// sparkles. This draws the same chart read (axes + trend) without those stars.
class InsightsIconNoStars extends StatelessWidget {
  const InsightsIconNoStars({
    super.key,
    required this.size,
    this.color,
    this.outlined = true,
  });

  final double size;
  final Color? color;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? const Color(0xFF000000);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _InsightsNoStarsPainter(color: c, outlined: outlined),
      ),
    );
  }
}

class _InsightsNoStarsPainter extends CustomPainter {
  _InsightsNoStarsPainter({required this.color, required this.outlined});

  final Color color;
  final bool outlined;

  /// Normalized 24×24dp icon grid (matches Material icon viewport).
  static final Path _axes = Path()
    ..moveTo(2.5, 18)
    ..lineTo(21, 18)
    ..moveTo(2.5, 18)
    ..lineTo(2.5, 4);

  static final Path _trend = Path()
    ..moveTo(5, 15.5)
    ..cubicTo(7.2, 13.8, 9.2, 14.2, 11.8, 12.6)
    ..cubicTo(14.2, 11.2, 16.5, 9, 21, 5.5);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 24.0;
    canvas.save();
    canvas.scale(s);

    final stroke = outlined ? 2.0 : 2.35;
    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (!outlined) {
      final fillPath = Path.from(_trend)
        ..lineTo(21, 18)
        ..lineTo(5, 18)
        ..close();
      canvas.drawPath(
        fillPath,
        Paint()
          ..color = color.withValues(alpha: 0.28)
          ..style = PaintingStyle.fill,
      );
    }

    canvas.drawPath(_axes, linePaint);
    canvas.drawPath(_trend, linePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _InsightsNoStarsPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.outlined != outlined;
  }
}
