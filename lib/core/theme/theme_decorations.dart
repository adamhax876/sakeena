import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'app_theme.dart';

/// Theme-specific visual decorations and styles
class ThemeDecorations {
  
  /// Get header decoration widget based on theme type
  static Widget getHeaderDecoration(AppThemeType type, {double height = 220}) {
    switch (type) {
      case AppThemeType.classic:
        return _ClassicHeaderDecoration(height: height);
      case AppThemeType.ocean:
        return _OceanHeaderDecoration(height: height);
      case AppThemeType.sunset:
        return _SunsetHeaderDecoration(height: height);
      case AppThemeType.nature:
        return _NatureHeaderDecoration(height: height);
      case AppThemeType.night:
        return _NightHeaderDecoration(height: height);
      case AppThemeType.royal:
        return _RoyalHeaderDecoration(height: height);
      case AppThemeType.ramadan:
        return _RamadanHeaderDecoration(height: height);
    }
  }

  /// Get card decoration based on theme
  static BoxDecoration getCardDecoration(AppThemeType type, BuildContext context) {
    final theme = Theme.of(context);
    
    switch (type) {
      case AppThemeType.classic:
        return BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.secondary.withOpacity(0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        );
      
      case AppThemeType.ocean:
        return BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.oceanSecondary.withOpacity(0.2),
              blurRadius: 12,
              offset: const Offset(0, 6),
              spreadRadius: 2,
            ),
          ],
        );
      
      case AppThemeType.sunset:
        return BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.sunsetPrimary.withOpacity(0.25),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
            BoxShadow(
              color: AppColors.sunsetSecondary.withOpacity(0.1),
              blurRadius: 25,
              spreadRadius: 5,
            ),
          ],
        );
      
      case AppThemeType.nature:
        return BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(8),
            bottomLeft: Radius.circular(8),
            bottomRight: Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.naturePrimary.withOpacity(0.15),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        );
      
      case AppThemeType.night:
        return BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.nightSecondary.withOpacity(0.2), width: 1),
          boxShadow: [
            BoxShadow(
              color: AppColors.nightPrimary.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        );
      
      case AppThemeType.royal:
        return BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.royalSecondary.withOpacity(0.4), width: 2),
          boxShadow: [
            BoxShadow(
              color: AppColors.royalPrimary.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        );
      
      case AppThemeType.ramadan:
        return BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.ramadanSecondary.withOpacity(0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: AppColors.ramadanLantern.withOpacity(0.2),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        );
    }
  }

  /// Get prayer card specific styling
  static BoxDecoration getPrayerCardDecoration(AppThemeType type, Color prayerColor, bool isNext) {
    final baseRadius = BorderRadius.circular(16);
    final glowOpacity = isNext ? 0.4 : 0.15;
    
    switch (type) {
      case AppThemeType.classic:
        return BoxDecoration(
          gradient: LinearGradient(
            colors: [
              prayerColor.withOpacity(0.1),
              prayerColor.withOpacity(0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: baseRadius,
          border: isNext 
              ? Border.all(color: prayerColor, width: 2)
              : Border.all(color: prayerColor.withOpacity(0.3), width: 1),
        );
      
      case AppThemeType.ramadan:
        return BoxDecoration(
          gradient: LinearGradient(
            colors: [
              prayerColor.withOpacity(0.15),
              AppColors.ramadanLantern.withOpacity(0.05),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: baseRadius,
          border: isNext 
              ? Border.all(color: AppColors.ramadanLantern, width: 2)
              : null,
          boxShadow: isNext ? [
            BoxShadow(
              color: AppColors.ramadanLantern.withOpacity(glowOpacity),
              blurRadius: 12,
              spreadRadius: 2,
            ),
          ] : null,
        );
      
      default:
        return BoxDecoration(
          color: prayerColor.withOpacity(0.1),
          borderRadius: baseRadius,
          border: isNext 
              ? Border.all(color: prayerColor, width: 2)
              : null,
          boxShadow: isNext ? [
            BoxShadow(
              color: prayerColor.withOpacity(glowOpacity),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ] : null,
        );
    }
  }
}

// ============ HEADER DECORATIONS ============

class _ClassicHeaderDecoration extends StatelessWidget {
  final double height;
  const _ClassicHeaderDecoration({required this.height});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(double.infinity, height),
      painter: _MosqueSilhouettePainter(),
    );
  }
}

class _MosqueSilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Draw golden glow at top
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.secondary.withOpacity(0.2),
          AppColors.secondary.withOpacity(0.05),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.5, size.height * 0.3),
        radius: size.width * 0.35,
      ));
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.3),
      size.width * 0.3,
      glowPaint,
    );

    // Main mosque with gold accent
    final goldPaint = Paint()
      ..color = AppColors.secondary.withOpacity(0.25)
      ..style = PaintingStyle.fill;

    final whitePaint = Paint()
      ..color = Colors.white.withOpacity(0.15)
      ..style = PaintingStyle.fill;

    // Central large dome
    final domePath = Path()
      ..moveTo(size.width * 0.25, size.height)
      ..quadraticBezierTo(
        size.width * 0.5, size.height * 0.35,
        size.width * 0.75, size.height,
      )
      ..close();
    canvas.drawPath(domePath, whitePaint);

    // Left minaret with crescent
    _drawMinaret(canvas, size, 0.12, goldPaint, whitePaint);
    
    // Right minaret with crescent
    _drawMinaret(canvas, size, 0.88, goldPaint, whitePaint);

    // Decorative arches at bottom
    for (var i = 0; i < 5; i++) {
      final archX = size.width * (0.3 + i * 0.1);
      _drawArch(canvas, Offset(archX, size.height), 20, whitePaint);
    }

    // Islamic geometric stars
    _drawGeometricPattern(canvas, size);
    
    // Golden crescents at top
    _drawCrescent(canvas, Offset(size.width * 0.5, size.height * 0.25), 15, goldPaint);
  }

  void _drawMinaret(Canvas canvas, Size size, double xRatio, Paint goldPaint, Paint whitePaint) {
    final x = size.width * xRatio;
    
    // Minaret body
    final minaretPath = Path()
      ..moveTo(x - 12, size.height)
      ..lineTo(x - 10, size.height * 0.35)
      ..lineTo(x, size.height * 0.28)
      ..lineTo(x + 10, size.height * 0.35)
      ..lineTo(x + 12, size.height)
      ..close();
    canvas.drawPath(minaretPath, whitePaint);
    
    // Crescent on top
    _drawCrescent(canvas, Offset(x, size.height * 0.22), 8, goldPaint);
  }

  void _drawCrescent(Canvas canvas, Offset center, double radius, Paint paint) {
    canvas.drawCircle(center, radius, paint);
    final shadowPaint = Paint()
      ..color = AppColors.primary.withOpacity(0.8)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(center.dx + radius * 0.4, center.dy), radius * 0.85, shadowPaint);
  }

  void _drawArch(Canvas canvas, Offset bottom, double height, Paint paint) {
    final path = Path()
      ..moveTo(bottom.dx - 15, bottom.dy)
      ..lineTo(bottom.dx - 15, bottom.dy - height * 0.6)
      ..quadraticBezierTo(bottom.dx, bottom.dy - height, bottom.dx + 15, bottom.dy - height * 0.6)
      ..lineTo(bottom.dx + 15, bottom.dy);
    canvas.drawPath(path, 
      Paint()
        ..color = paint.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
    );
  }

  void _drawGeometricPattern(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.secondary.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Draw Islamic geometric octagon stars
    for (var i = 0; i < 7; i++) {
      final x = size.width * (0.08 + i * 0.14);
      final y = size.height * 0.15;
      _drawStar(canvas, Offset(x, y), 12, paint);
    }
    
    // Second row
    for (var i = 0; i < 6; i++) {
      final x = size.width * (0.15 + i * 0.14);
      final y = size.height * 0.08;
      _drawStar(canvas, Offset(x, y), 8, paint);
    }
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = (i * math.pi / 4) - math.pi / 2;
      final r = i.isEven ? radius : radius * 0.45;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
    
    // Fill with lighter color
    canvas.drawPath(path, 
      Paint()
        ..color = paint.color.withOpacity(0.05)
        ..style = PaintingStyle.fill
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OceanHeaderDecoration extends StatelessWidget {
  final double height;
  const _OceanHeaderDecoration({required this.height});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(double.infinity, height),
      painter: _WavesPainter(),
    );
  }
}

class _WavesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Wave 1
    final paint1 = Paint()
      ..color = AppColors.oceanSecondary.withOpacity(0.15)
      ..style = PaintingStyle.fill;

    final path1 = Path()
      ..moveTo(0, size.height * 0.7)
      ..quadraticBezierTo(size.width * 0.25, size.height * 0.6, size.width * 0.5, size.height * 0.7)
      ..quadraticBezierTo(size.width * 0.75, size.height * 0.8, size.width, size.height * 0.7)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path1, paint1);

    // Wave 2
    final paint2 = Paint()
      ..color = AppColors.oceanSecondary.withOpacity(0.1)
      ..style = PaintingStyle.fill;

    final path2 = Path()
      ..moveTo(0, size.height * 0.8)
      ..quadraticBezierTo(size.width * 0.3, size.height * 0.75, size.width * 0.6, size.height * 0.85)
      ..quadraticBezierTo(size.width * 0.85, size.height * 0.9, size.width, size.height * 0.8)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SunsetHeaderDecoration extends StatelessWidget {
  final double height;
  const _SunsetHeaderDecoration({required this.height});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(double.infinity, height),
      painter: _DesertDunesPainter(),
    );
  }
}

class _DesertDunesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Sun glow
    final sunPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.sunsetSecondary.withOpacity(0.3),
          AppColors.sunsetPrimary.withOpacity(0.1),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.5, size.height * 0.3),
        radius: size.width * 0.4,
      ));

    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.3),
      size.width * 0.2,
      sunPaint,
    );

    // Dunes
    final dunePaint = Paint()
      ..color = AppColors.sunsetPrimary.withOpacity(0.15)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(size.width * 0.2, size.height * 0.6, size.width * 0.4, size.height * 0.75)
      ..quadraticBezierTo(size.width * 0.6, size.height * 0.85, size.width * 0.8, size.height * 0.7)
      ..quadraticBezierTo(size.width * 0.9, size.height * 0.65, size.width, size.height * 0.8)
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(path, dunePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NatureHeaderDecoration extends StatelessWidget {
  final double height;
  const _NatureHeaderDecoration({required this.height});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(double.infinity, height),
      painter: _TreeSilhouettePainter(),
    );
  }
}

class _TreeSilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.naturePrimary.withOpacity(0.15)
      ..style = PaintingStyle.fill;

    // Tree 1 (left)
    _drawTree(canvas, size, 0.15, 0.8, paint);
    
    // Tree 2 (center-left)
    _drawTree(canvas, size, 0.35, 0.7, paint);
    
    // Tree 3 (center-right)
    _drawTree(canvas, size, 0.65, 0.75, paint);
    
    // Tree 4 (right)
    _drawTree(canvas, size, 0.85, 0.85, paint);

    // Floating leaves
    final leafPaint = Paint()
      ..color = AppColors.natureSecondary.withOpacity(0.2)
      ..style = PaintingStyle.fill;

    for (var i = 0; i < 8; i++) {
      final x = size.width * (0.1 + i * 0.12);
      final y = size.height * (0.2 + (i % 3) * 0.1);
      _drawLeaf(canvas, Offset(x, y), 8, leafPaint);
    }
  }

  void _drawTree(Canvas canvas, Size size, double xRatio, double heightRatio, Paint paint) {
    final x = size.width * xRatio;
    final treeHeight = size.height * heightRatio;
    final path = Path()
      ..moveTo(x - 20, size.height)
      ..lineTo(x, size.height - treeHeight)
      ..lineTo(x + 20, size.height)
      ..close();
    canvas.drawPath(path, paint);
    
    // Tree crown
    canvas.drawCircle(
      Offset(x, size.height - treeHeight),
      25,
      paint,
    );
  }

  void _drawLeaf(Canvas canvas, Offset center, double size, Paint paint) {
    final path = Path()
      ..moveTo(center.dx, center.dy - size)
      ..quadraticBezierTo(center.dx + size, center.dy, center.dx, center.dy + size)
      ..quadraticBezierTo(center.dx - size, center.dy, center.dx, center.dy - size);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NightHeaderDecoration extends StatelessWidget {
  final double height;
  const _NightHeaderDecoration({required this.height});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(double.infinity, height),
      painter: _StarryNightPainter(),
    );
  }
}

class _StarryNightPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42); // Fixed seed for consistent stars
    
    // Draw stars
    for (var i = 0; i < 30; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height * 0.7;
      final radius = random.nextDouble() * 2 + 0.5;
      final opacity = random.nextDouble() * 0.5 + 0.3;
      
      final starPaint = Paint()
        ..color = Colors.white.withOpacity(opacity)
        ..style = PaintingStyle.fill;
      
      canvas.drawCircle(Offset(x, y), radius, starPaint);
    }

    // Crescent moon
    final moonPaint = Paint()
      ..color = AppColors.nightSecondary.withOpacity(0.4)
      ..style = PaintingStyle.fill;

    final moonCenter = Offset(size.width * 0.8, size.height * 0.25);
    canvas.drawCircle(moonCenter, 25, moonPaint);
    
    // Moon shadow
    final shadowPaint = Paint()
      ..color = AppColors.nightBackground
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(moonCenter.dx + 10, moonCenter.dy - 5), 22, shadowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RoyalHeaderDecoration extends StatelessWidget {
  final double height;
  const _RoyalHeaderDecoration({required this.height});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(double.infinity, height),
      painter: _RoyalPatternPainter(),
    );
  }
}

class _RoyalPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.royalSecondary.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Royal frame corners
    _drawCornerOrnament(canvas, const Offset(20, 20), paint);
    _drawCornerOrnament(canvas, Offset(size.width - 20, 20), paint, flipX: true);

    // Crown
    _drawCrown(canvas, Offset(size.width / 2, 50), paint);

    // Decorative lines
    final linePaint = Paint()
      ..color = AppColors.royalSecondary.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    canvas.drawLine(
      Offset(50, size.height * 0.3),
      Offset(size.width - 50, size.height * 0.3),
      linePaint,
    );
  }

  void _drawCornerOrnament(Canvas canvas, Offset position, Paint paint, {bool flipX = false}) {
    final path = Path();
    final dir = flipX ? -1.0 : 1.0;
    
    path.moveTo(position.dx, position.dy + 30);
    path.lineTo(position.dx, position.dy);
    path.lineTo(position.dx + 30 * dir, position.dy);
    
    // Curl
    path.moveTo(position.dx + 15 * dir, position.dy);
    path.quadraticBezierTo(
      position.dx + 25 * dir, position.dy + 15,
      position.dx + 15 * dir, position.dy + 25,
    );
    
    canvas.drawPath(path, paint);
  }

  void _drawCrown(Canvas canvas, Offset center, Paint paint) {
    final fillPaint = Paint()
      ..color = AppColors.royalSecondary.withOpacity(0.2)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(center.dx - 25, center.dy + 15)
      ..lineTo(center.dx - 20, center.dy - 5)
      ..lineTo(center.dx - 10, center.dy + 5)
      ..lineTo(center.dx, center.dy - 15)
      ..lineTo(center.dx + 10, center.dy + 5)
      ..lineTo(center.dx + 20, center.dy - 5)
      ..lineTo(center.dx + 25, center.dy + 15)
      ..close();

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RamadanHeaderDecoration extends StatelessWidget {
  final double height;
  const _RamadanHeaderDecoration({required this.height});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(double.infinity, height),
      painter: _RamadanLanternPainter(),
    );
  }
}

class _RamadanLanternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Mosque silhouette at bottom
    final mosquePaint = Paint()
      ..color = AppColors.ramadanMosque.withOpacity(0.5)
      ..style = PaintingStyle.fill;

    final mosquePath = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.7)
      ..lineTo(size.width * 0.1, size.height * 0.7)
      ..lineTo(size.width * 0.1, size.height * 0.5) // Minaret
      ..lineTo(size.width * 0.12, size.height * 0.45)
      ..lineTo(size.width * 0.14, size.height * 0.5)
      ..lineTo(size.width * 0.14, size.height * 0.7)
      ..quadraticBezierTo(size.width * 0.3, size.height * 0.5, size.width * 0.5, size.height * 0.7) // Dome
      ..lineTo(size.width * 0.86, size.height * 0.7)
      ..lineTo(size.width * 0.86, size.height * 0.5) // Minaret
      ..lineTo(size.width * 0.88, size.height * 0.45)
      ..lineTo(size.width * 0.9, size.height * 0.5)
      ..lineTo(size.width * 0.9, size.height * 0.7)
      ..lineTo(size.width, size.height * 0.7)
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(mosquePath, mosquePaint);

    // Hanging lanterns
    _drawLantern(canvas, Offset(size.width * 0.2, 40), 20);
    _drawLantern(canvas, Offset(size.width * 0.4, 60), 16);
    _drawLantern(canvas, Offset(size.width * 0.6, 45), 18);
    _drawLantern(canvas, Offset(size.width * 0.8, 55), 15);

    // Crescent moon
    final moonPaint = Paint()
      ..color = AppColors.ramadanSecondary.withOpacity(0.5)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.35), 20, moonPaint);
    
    final shadowPaint = Paint()
      ..color = AppColors.ramadanBackground
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size.width * 0.5 + 8, size.height * 0.35 - 3), 17, shadowPaint);

    // Stars
    final starPaint = Paint()
      ..color = AppColors.ramadanSecondary.withOpacity(0.4)
      ..style = PaintingStyle.fill;

    for (var i = 0; i < 15; i++) {
      final x = (size.width / 16) * (i + 1);
      final y = 20.0 + (i % 3) * 15;
      canvas.drawCircle(Offset(x, y), 1.5, starPaint);
    }
  }

  void _drawLantern(Canvas canvas, Offset top, double size) {
    // String
    final stringPaint = Paint()
      ..color = AppColors.ramadanSecondary.withOpacity(0.3)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(top.dx, 0), top, stringPaint);

    // Lantern glow
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.ramadanLantern.withOpacity(0.4),
          AppColors.ramadanLantern.withOpacity(0.1),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: Offset(top.dx, top.dy + size), radius: size * 2));

    canvas.drawCircle(Offset(top.dx, top.dy + size), size * 1.5, glowPaint);

    // Lantern body
    final lanternPaint = Paint()
      ..color = AppColors.ramadanLantern.withOpacity(0.6)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(top.dx - size * 0.4, top.dy)
      ..lineTo(top.dx - size * 0.6, top.dy + size * 0.3)
      ..lineTo(top.dx - size * 0.5, top.dy + size * 1.5)
      ..quadraticBezierTo(top.dx, top.dy + size * 1.8, top.dx + size * 0.5, top.dy + size * 1.5)
      ..lineTo(top.dx + size * 0.6, top.dy + size * 0.3)
      ..lineTo(top.dx + size * 0.4, top.dy)
      ..close();

    canvas.drawPath(path, lanternPaint);

    // Lantern top
    final topPaint = Paint()
      ..color = AppColors.ramadanSecondary.withOpacity(0.7)
      ..style = PaintingStyle.fill;

    canvas.drawRect(
      Rect.fromCenter(center: top, width: size * 0.5, height: size * 0.2),
      topPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
