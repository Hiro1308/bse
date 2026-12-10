import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/theme/pixel_colors.dart';

/// Fondo de tablas de madera con vetas, juntas y clavos.
class PixelWoodBackground extends StatelessWidget {
  const PixelWoodBackground({
    super.key,
    required this.child,
    this.plankHeight = 56,
  });

  final Widget child;
  final double plankHeight;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(painter: _WoodPlanksPainter(plankHeight)),
          ),
        ),
        child,
      ],
    );
  }
}

class _WoodPlanksPainter extends CustomPainter {
  _WoodPlanksPainter(this.plankHeight);

  final double plankHeight;

  static const _tones = [
    Color(0xFF4E311C),
    Color(0xFF55361F),
    Color(0xFF5C3A21),
    Color(0xFF4A2E1A),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    canvas.drawRect(Offset.zero & size, p..color = PixelColors.woodDark);

    final rnd = math.Random(7);
    final grain = PixelColors.woodDarkest.withValues(alpha: .35);
    final light = PixelColors.woodLight.withValues(alpha: .55);

    for (var y = 0.0; y < size.height; y += plankHeight) {
      var x = -(rnd.nextDouble() * 160);
      while (x < size.width) {
        final len = 160 + rnd.nextDouble() * 220;
        final r = Rect.fromLTWH(x, y, len, plankHeight);

        canvas.drawRect(r, p..color = _tones[rnd.nextInt(_tones.length)]);

        // Vetas
        for (var g = 0; g < 6; g++) {
          final gy = r.top + 6 + rnd.nextDouble() * (plankHeight - 16);
          final gx = r.left + rnd.nextDouble() * len * .7;
          final gl = 18 + rnd.nextDouble() * len * .35;
          canvas.drawRect(
            Rect.fromLTWH(gx.floorToDouble(), gy.floorToDouble(), gl, 2),
            p..color = grain,
          );
        }

        // Bordes de la tabla: luz arriba, sombra abajo, junta a la derecha
        canvas.drawRect(Rect.fromLTWH(r.left, r.top, r.width, 2),
            p..color = light);
        canvas.drawRect(Rect.fromLTWH(r.left, r.bottom - 3, r.width, 3),
            p..color = PixelColors.woodDarkest);
        canvas.drawRect(Rect.fromLTWH(r.right - 3, r.top, 3, r.height),
            p..color = PixelColors.woodDarkest);

        // Clavos
        for (final ny in [r.top + 8, r.bottom - 14]) {
          canvas.drawRect(Rect.fromLTWH(r.left + 8, ny, 5, 5),
              p..color = PixelColors.ironDark);
          canvas.drawRect(Rect.fromLTWH(r.left + 9, ny + 1, 2, 2),
              p..color = PixelColors.iron);
        }

        x += len;
      }
    }
  }

  @override
  bool shouldRepaint(_WoodPlanksPainter old) => old.plankHeight != plankHeight;
}

/// Patrón cuadriculado (tablero) para dar textura retro sutil,
/// por ejemplo detrás del personaje.
class PixelCheckerBackground extends StatelessWidget {
  const PixelCheckerBackground({
    super.key,
    required this.child,
    this.cell = 8,
    this.a = PixelColors.parchmentDark,
    this.b = PixelColors.parchment,
  });

  final Widget child;
  final double cell;
  final Color a;
  final Color b;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _CheckerPainter(cell, a, b), child: child);
  }
}

class _CheckerPainter extends CustomPainter {
  _CheckerPainter(this.cell, this.a, this.b);

  final double cell;
  final Color a;
  final Color b;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    canvas.drawRect(Offset.zero & size, p..color = b);
    p.color = a;
    final cols = (size.width / cell).ceil();
    final rows = (size.height / cell).ceil();
    for (var y = 0; y < rows; y++) {
      for (var x = (y % 2); x < cols; x += 2) {
        canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), p);
      }
    }
  }

  @override
  bool shouldRepaint(_CheckerPainter old) =>
      old.cell != cell || old.a != a || old.b != b;
}
