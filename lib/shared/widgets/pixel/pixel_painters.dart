import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/theme/pixel_colors.dart';
import 'pixel_border.dart';
import 'pixel_style.dart';

/// Pinta un panel pixel: sombra dura, contorno, bisel luz/sombra,
/// relleno y (opcional) vetas de madera y remaches en las esquinas.
///
/// La sombra ocupa los últimos [shadow] px de alto del widget.
class PixelFramePainter extends CustomPainter {
  const PixelFramePainter({
    required this.style,
    this.shadow = 0,
    this.rivets = false,
  });

  final PixelStyle style;
  final double shadow;
  final bool rivets;

  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromLTWH(0, 0, size.width, size.height - shadow);
    if (body.width <= 0 || body.height <= 0) return;

    final p = Paint()..isAntiAlias = false;
    final step = style.pixel;

    if (shadow > 0) {
      canvas.drawPath(
        pixelRectPath(body.shift(Offset(0, shadow)), step),
        p..color = PixelColors.shadow,
      );
    }

    // Contorno
    canvas.drawPath(pixelRectPath(body, step), p..color = style.outline);

    // Bisel: sombra abajo/derecha, luz arriba/izquierda
    final bevel = body.deflate(style.outlineWidth);
    final b = style.border;
    canvas.drawPath(pixelRectPath(bevel, step), p..color = style.borderDark);
    canvas.drawPath(
      pixelRectPath(
        Rect.fromLTRB(bevel.left, bevel.top, bevel.right - b, bevel.bottom - b),
        step,
      ),
      p..color = style.borderLight,
    );

    // Relleno
    final fill = bevel.deflate(b);
    if (fill.width <= 0 || fill.height <= 0) return;
    final fillPath = pixelRectPath(fill, math.max(0, step - 1));
    canvas.drawPath(fillPath, p..color = style.bg);

    final grain = style.grain;
    if (grain != null) _paintGrain(canvas, fill, fillPath, grain);
    if (rivets) _paintRivets(canvas, body);
  }

  void _paintGrain(Canvas canvas, Rect fill, Path clip, Color grain) {
    canvas.save();
    canvas.clipPath(clip);
    final rnd = math.Random(fill.width.toInt() * 31 + fill.height.toInt());
    final gp = Paint()
      ..isAntiAlias = false
      ..color = grain.withValues(alpha: .55);
    for (var y = fill.top + 3; y < fill.bottom; y += 5 + rnd.nextInt(6)) {
      var x = fill.left + rnd.nextDouble() * 24;
      while (x < fill.right) {
        final len = 12 + rnd.nextDouble() * 48;
        canvas.drawRect(
          Rect.fromLTWH(x.floorToDouble(), y.floorToDouble(), len, 1.5),
          gp,
        );
        x += len + 10 + rnd.nextDouble() * 36;
      }
    }
    canvas.restore();
  }

  void _paintRivets(Canvas canvas, Rect body) {
    const r = 5.0;
    final inset = style.frame + 4;
    final p = Paint()..isAntiAlias = false;
    for (final c in [
      Offset(body.left + inset, body.top + inset),
      Offset(body.right - inset - r, body.top + inset),
      Offset(body.left + inset, body.bottom - inset - r),
      Offset(body.right - inset - r, body.bottom - inset - r),
    ]) {
      canvas.drawRect(Rect.fromLTWH(c.dx, c.dy, r, r),
          p..color = PixelColors.ironDark);
      canvas.drawRect(Rect.fromLTWH(c.dx + 1, c.dy + 1, r - 3, r - 3),
          p..color = PixelColors.iron);
    }
  }

  @override
  bool shouldRepaint(PixelFramePainter old) =>
      old.style != style || old.shadow != shadow || old.rivets != rivets;
}
