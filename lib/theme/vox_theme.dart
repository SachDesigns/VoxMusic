import 'package:flutter/material.dart';
import '../models/song_model.dart';

class VoxTheme {
  static const List<ThemePalette> palettes = [
    ThemePalette(
      id: 'classic',
      name: 'Classic 80s Vox',
      yellow: Color(0xFFFFDE00),
      pink: Color(0xFFFF0080),
      cyan: Color(0xFF00FFFF),
      red: Color(0xFFFF3333),
      purple: Color(0xFF8A2BE2),
      dark: Color(0xFF111111),
      bg: Color(0xFFF4F4F6),
      cardBg: Color(0xFFFFFFFF),
      text: Color(0xFF111111),
    ),
    ThemePalette(
      id: 'cyberpunk',
      name: 'Cyberpunk Neon Matrix',
      yellow: Color(0xFFE5FF00),
      pink: Color(0xFFE91E63),
      cyan: Color(0xFF00F0FF),
      red: Color(0xFFFF2A2A),
      purple: Color(0xFFB026FF),
      dark: Color(0xFF0D0D14),
      bg: Color(0xFF161622),
      cardBg: Color(0xFF222234),
      text: Color(0xFFFFFFFF),
    ),
    ThemePalette(
      id: 'sunset',
      name: 'Sunset Arcade 90s',
      yellow: Color(0xFFFFB800),
      pink: Color(0xFFFF4D80),
      cyan: Color(0xFF19E6BA),
      red: Color(0xFFFF5E36),
      purple: Color(0xFF6B48FF),
      dark: Color(0xFF1A1A1A),
      bg: Color(0xFFFFF7EC),
      cardBg: Color(0xFFFFFFFF),
      text: Color(0xFF1A1A1A),
    ),
    ThemePalette(
      id: 'mono',
      name: 'Neo Brutalist Mono',
      yellow: Color(0xFFE0E0E0),
      pink: Color(0xFFCCCCCC),
      cyan: Color(0xFFB8B8B8),
      red: Color(0xFF666666),
      purple: Color(0xFF999999),
      dark: Color(0xFF000000),
      bg: Color(0xFFEAEAEA),
      cardBg: Color(0xFFFFFFFF),
      text: Color(0xFF000000),
    ),
    ThemePalette(
      id: 'amoled',
      name: 'AMOLED Pure Black',
      yellow: Color(0xFFFFB800),
      pink: Color(0xFFD81B60),
      cyan: Color(0xFF00F0FF),
      red: Color(0xFFFF2A2A),
      purple: Color(0xFFB026FF),
      dark: Color(0xFF222222),
      bg: Color(0xFF000000),
      cardBg: Color(0xFF0A0A0A),
      text: Color(0xFFFFFFFF),
    ),
    ThemePalette(
      id: 'midnight',
      name: 'Midnight Deep Blue',
      yellow: Color(0xFFFFD166),
      pink: Color(0xFFB56576),
      cyan: Color(0xFF118AB2),
      red: Color(0xFFE02A4C),
      purple: Color(0xFF073B4C),
      dark: Color(0xFF001219),
      bg: Color(0xFF001A24),
      cardBg: Color(0xFF00293D),
      text: Color(0xFFE0E1DD),
    ),
  ];

  static BoxBorder thickBorder(Color darkColor) =>
      Border.all(color: darkColor, width: 3.0);

  static List<BoxShadow> hardShadow(Color darkColor, {Offset offset = const Offset(4, 4)}) => [
        BoxShadow(
          color: darkColor,
          offset: offset,
          blurRadius: 0,
          spreadRadius: 0,
        ),
      ];
}


class DottedBackgroundPainter extends CustomPainter {
  final Color dotColor;
  final double spacing;
  final double radius;

  DottedBackgroundPainter({
    required this.dotColor,
    this.spacing = 22.0,
    this.radius = 1.6,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;

    for (double i = 0; i < size.width; i += spacing) {
      for (double j = 0; j < size.height; j += spacing) {
        canvas.drawCircle(Offset(i, j), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant DottedBackgroundPainter oldDelegate) =>
      oldDelegate.dotColor != dotColor;
}

class TrianglePainter extends CustomPainter {
  final Color color;
  final Color darkColor;

  TrianglePainter({required this.color, required this.darkColor});

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()..color = color..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = darkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(size.width / 2, 2)
      ..lineTo(size.width - 2, size.height - 2)
      ..lineTo(2, size.height - 2)
      ..close();

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant TrianglePainter oldDelegate) => false;
}

class SquigglePainter extends CustomPainter {
  final Color color;

  SquigglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(0, size.height * 0.5)
      ..quadraticBezierTo(size.width * 0.25, 0, size.width * 0.5, size.height * 0.5)
      ..quadraticBezierTo(size.width * 0.75, size.height, size.width, size.height * 0.5);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant SquigglePainter oldDelegate) => false;
}
