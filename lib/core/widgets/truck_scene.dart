import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/brand_palette.dart';
import '../error/failure_message.dart';

class TruckScene extends StatelessWidget {
  const TruckScene({required this.screen, super.key});

  final ErrorScreen screen;

  static const double width = 300;
  static const double height = 170;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: TruckPainter(palette: palette, screen: screen),
                ),
              ),
              Positioned(
                left: 38,
                top: 66,
                width: 128,
                height: 50,
                child: Image.asset(
                  'assets/brand/klan_logo_source.png',
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              ),
              if (screen == ErrorScreen.cantLoad)
                Positioned(
                  right: 18,
                  top: 6,
                  child: _Badge(icon: Icons.wifi_off_rounded, palette: palette),
                ),
              if (screen == ErrorScreen.noAccess)
                Positioned(
                  right: 18,
                  top: 6,
                  child: _Badge(icon: Icons.lock_outline, palette: palette),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.palette});

  final IconData icon;
  final BrandPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: palette.surface,
        shape: BoxShape.circle,
        border: Border.all(color: palette.text, width: 2.5),
      ),
      child: Icon(icon, size: 26, color: palette.text),
    );
  }
}

class TruckPainter extends CustomPainter {
  const TruckPainter({required this.palette, required this.screen});

  final BrandPalette palette;
  final ErrorScreen screen;

  static const Color _trailer = Color(0xFFFFFFFF);
  static const Color _tyre = Color(0xFF1A151E);
  static const Color _hub = Color(0xFFB9B3C0);

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = palette.text
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(
      const Offset(150, 92),
      86,
      Paint()..color = palette.primaryContainer,
    );

    _road(canvas, ink);
    _truck(canvas, ink);
    switch (screen) {
      case ErrorScreen.cantLoad:
        _cones(canvas, ink);
      case ErrorScreen.noAccess:
        _stopSign(canvas, ink);
      case ErrorScreen.unexpected:
        _smoke(canvas);
        _hazard(canvas, ink);
    }
  }

  void _road(Canvas canvas, Paint ink) {
    canvas.drawLine(const Offset(6, 144), const Offset(294, 144), ink);
    final dash = Paint()
      ..color = palette.muted
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var x = 18.0; x < 280; x += 36) {
      canvas.drawLine(Offset(x, 158), Offset(x + 18, 158), dash);
    }
  }

  void _truck(Canvas canvas, Paint ink) {
    final trailer = RRect.fromRectAndRadius(
      const Rect.fromLTRB(26, 46, 196, 124),
      const Radius.circular(8),
    );
    canvas.drawRRect(trailer, Paint()..color = _trailer);
    canvas.drawRRect(trailer, ink);

    final cab = Path()
      ..moveTo(204, 124)
      ..lineTo(204, 60)
      ..lineTo(244, 60)
      ..lineTo(268, 92)
      ..lineTo(270, 124)
      ..close();
    canvas.drawPath(cab, Paint()..color = palette.purple);
    canvas.drawPath(cab, ink);

    final window = Path()
      ..moveTo(214, 68)
      ..lineTo(240, 68)
      ..lineTo(257, 92)
      ..lineTo(214, 92)
      ..close();
    canvas.drawPath(window, Paint()..color = palette.primaryContainer);
    canvas.drawPath(window, ink..strokeWidth = 2.5);
    ink.strokeWidth = 3;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(196, 124, 276, 132),
        const Radius.circular(3),
      ),
      Paint()..color = palette.text,
    );
    canvas.drawCircle(
      const Offset(266, 108),
      4,
      Paint()..color = const Color(0xFFFFD84D),
    );
    canvas.drawCircle(const Offset(266, 108), 4, ink..strokeWidth = 1.8);
    ink.strokeWidth = 3;

    for (final x in [58.0, 92.0, 232.0]) {
      _wheel(canvas, Offset(x, 132));
    }
  }

  void _wheel(Canvas canvas, Offset centre) {
    canvas.drawCircle(centre, 14, Paint()..color = _tyre);
    canvas.drawCircle(centre, 6, Paint()..color = _hub);
    canvas.drawCircle(
      centre,
      14,
      Paint()
        ..color = palette.surface
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _cones(Canvas canvas, Paint ink) {
    for (final x in [8.0, 20.0]) {
      final cone = Path()
        ..moveTo(x, 144)
        ..lineTo(x + 4, 122)
        ..lineTo(x + 8, 144)
        ..close();
      canvas.drawPath(cone, Paint()..color = palette.warning);
      canvas.drawPath(cone, ink..strokeWidth = 2);
      canvas.drawLine(
        Offset(x + 1.6, 133),
        Offset(x + 6.4, 133),
        Paint()
          ..color = _trailer
          ..strokeWidth = 2.5,
      );
    }
    ink.strokeWidth = 3;
  }

  void _stopSign(Canvas canvas, Paint ink) {
    canvas.drawLine(const Offset(286, 144), const Offset(286, 84), ink);
    canvas.drawCircle(const Offset(286, 70), 15, Paint()..color = palette.bad);
    canvas.drawCircle(const Offset(286, 70), 15, ink..strokeWidth = 2.5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(275, 66, 297, 74),
        const Radius.circular(2),
      ),
      Paint()..color = _trailer,
    );
    ink.strokeWidth = 3;
  }

  void _smoke(Canvas canvas) {
    final puff = Paint()..color = palette.muted.withValues(alpha: 0.55);
    canvas.drawCircle(const Offset(232, 46), 7, puff);
    canvas.drawCircle(const Offset(242, 32), 9, puff);
    canvas.drawCircle(const Offset(256, 18), 11, puff);
  }

  void _hazard(Canvas canvas, Paint ink) {
    final triangle = Path()
      ..moveTo(276, 144)
      ..lineTo(288, 112)
      ..lineTo(300, 144)
      ..close();
    canvas.drawPath(triangle, Paint()..color = palette.warning);
    canvas.drawPath(triangle, ink..strokeWidth = 2.5);
    final mark = TextPainter(
      text: const TextSpan(
        text: '!',
        style: TextStyle(
          color: Color(0xFF1A151E),
          fontSize: 20,
          fontWeight: FontWeight.w800,
          fontFamily: 'Onest',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    mark.paint(canvas, Offset(288 - mark.width / 2, 143 - mark.height));
    ink.strokeWidth = 3;
  }

  @override
  bool shouldRepaint(TruckPainter oldDelegate) =>
      oldDelegate.palette != palette || oldDelegate.screen != screen;
}
