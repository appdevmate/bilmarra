import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Original Bilmarra logo concept: a shopping bag carrying a travel path
/// between two points (two people connected), on a rounded tile.
/// Drawn in code, so it scales and needs no image files.
class BilmarraLogo extends StatelessWidget {
  const BilmarraLogo({this.size = 72, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    // Decorative: hidden from screen readers. Each screen's title says
    // where the user is.
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: const CustomPaint(painter: _LogoPainter()),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.shortestSide;
    final RRect tile = RRect.fromRectAndRadius(
      Offset.zero & Size.square(s),
      Radius.circular(s * 0.28),
    );
    canvas.drawRRect(tile, Paint()..color = AppColors.primary);

    // Shopping bag body: a trapezoid, wider at the bottom.
    final Path bag = Path()
      ..moveTo(s * 0.30, s * 0.38)
      ..lineTo(s * 0.70, s * 0.38)
      ..lineTo(s * 0.76, s * 0.78)
      ..quadraticBezierTo(s * 0.765, s * 0.82, s * 0.72, s * 0.82)
      ..lineTo(s * 0.28, s * 0.82)
      ..quadraticBezierTo(s * 0.235, s * 0.82, s * 0.24, s * 0.78)
      ..close();
    canvas.drawPath(bag, Paint()..color = AppColors.white);

    // Two thin handles.
    final Paint handle = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.04
      ..strokeCap = StrokeCap.round;
    for (final double cx in <double>[0.41, 0.59]) {
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(s * cx, s * 0.38),
          width: s * 0.12,
          height: s * 0.22,
        ),
        math.pi,
        math.pi,
        false,
        handle,
      );
    }

    // A travel path with two points: traveler and customer, connected.
    final Paint path = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.035
      ..strokeCap = StrokeCap.round;
    final Path route = Path()
      ..moveTo(s * 0.35, s * 0.72)
      ..cubicTo(s * 0.46, s * 0.50, s * 0.54, s * 0.80, s * 0.65, s * 0.56);
    canvas.drawPath(route, path);
    final Paint dot = Paint()..color = AppColors.accent;
    canvas.drawCircle(Offset(s * 0.35, s * 0.72), s * 0.05, dot);
    canvas.drawCircle(Offset(s * 0.65, s * 0.56), s * 0.05, dot);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
