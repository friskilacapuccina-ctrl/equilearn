import 'package:flutter/material.dart';

/// Calm, lightweight garden scenery used behind learning choices.
class GardenScene extends StatelessWidget {
  const GardenScene({super.key, this.child, this.compact = false});

  final Widget? child;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final compactLayout = compact || MediaQuery.sizeOf(context).width < 600;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE8E7), Color(0xFFFFF4E8)],
        ),
      ),
      child: CustomPaint(
        painter: _GardenPainter(compact: compactLayout),
        child: child,
      ),
    );
  }
}

class _GardenPainter extends CustomPainter {
  const _GardenPainter({required this.compact});
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final groundTop = h * (compact ? .90 : .70);
    final grass = Paint()..color = const Color(0xFF8ACB56);
    final hill = Path()
      ..moveTo(0, groundTop + h * .08)
      ..quadraticBezierTo(
        w * .35,
        groundTop - h * .05,
        w * .62,
        groundTop + h * .04,
      )
      ..quadraticBezierTo(w * .82, groundTop + h * .12, w, groundTop - h * .01)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hill, grass);

    final farGrass = Paint()..color = const Color(0xFFB4DC6B);
    final farHill = Path()
      ..moveTo(0, groundTop + h * .13)
      ..quadraticBezierTo(
        w * .22,
        groundTop + h * .03,
        w * .48,
        groundTop + h * .12,
      )
      ..quadraticBezierTo(w * .76, groundTop + h * .18, w, groundTop + h * .05)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(farHill, farGrass);

    if (!compact) {
      final fence = Paint()
        ..color = const Color(0xFFC87943)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round;
      final fenceY = groundTop + h * .13;
      canvas.drawLine(Offset(0, fenceY), Offset(w * .28, fenceY), fence);
      canvas.drawLine(
        Offset(0, fenceY + 14),
        Offset(w * .28, fenceY + 14),
        fence,
      );
      for (var x = 8.0; x < w * .28; x += 22) {
        canvas.drawLine(Offset(x, fenceY - 10), Offset(x, fenceY + 24), fence);
      }
      _drawTree(canvas, Offset(w * .91, groundTop - h * .04), h * .16);
      _drawBush(canvas, Offset(w * .09, groundTop + h * .02), h * .07);
    }

    final flower = Paint()..color = const Color(0xFFFFF7D6);
    for (final offset in [
      Offset(w * .36, groundTop + h * .18),
      Offset(w * .55, groundTop + h * .22),
      Offset(w * .72, groundTop + h * .17),
    ]) {
      canvas.drawCircle(offset, 3.5, flower);
    }
  }

  void _drawTree(Canvas canvas, Offset base, double radius) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: base.translate(0, radius * .38),
          width: radius * .3,
          height: radius,
        ),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF98613E),
    );
    final leaves = Paint()..color = const Color(0xFF39934A);
    for (final point in [
      base.translate(0, -radius * .36),
      base.translate(-radius * .36, -radius * .1),
      base.translate(radius * .36, -radius * .1),
      base.translate(0, radius * .05),
    ]) {
      canvas.drawCircle(point, radius * .39, leaves);
    }
    final fruit = Paint()..color = const Color(0xFFE95052);
    canvas.drawCircle(
      base.translate(-radius * .24, -radius * .18),
      radius * .09,
      fruit,
    );
    canvas.drawCircle(
      base.translate(radius * .23, -radius * .06),
      radius * .09,
      fruit,
    );
  }

  void _drawBush(Canvas canvas, Offset center, double radius) {
    final paint = Paint()..color = const Color(0xFF358C48);
    for (var i = -1; i <= 1; i++) {
      canvas.drawCircle(
        center.translate(i * radius * .55, 0),
        radius * .62,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GardenPainter oldDelegate) =>
      oldDelegate.compact != compact;
}
