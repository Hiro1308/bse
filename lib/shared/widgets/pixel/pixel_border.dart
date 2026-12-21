import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Rectángulo con esquinas escalonadas (dos escalones de [step] px),
/// la forma base de todos los paneles y botones pixel.
Path pixelRectPath(Rect r, double step) {
  final s = math.max(0.0, math.min(step, math.min(r.width, r.height) / 4));
  if (s == 0) return Path()..addRect(r);
  final l = r.left, t = r.top, rt = r.right, b = r.bottom;
  return Path()
    ..moveTo(l + 2 * s, t)
    ..lineTo(rt - 2 * s, t)
    ..lineTo(rt - 2 * s, t + s)
    ..lineTo(rt - s, t + s)
    ..lineTo(rt - s, t + 2 * s)
    ..lineTo(rt, t + 2 * s)
    ..lineTo(rt, b - 2 * s)
    ..lineTo(rt - s, b - 2 * s)
    ..lineTo(rt - s, b - s)
    ..lineTo(rt - 2 * s, b - s)
    ..lineTo(rt - 2 * s, b)
    ..lineTo(l + 2 * s, b)
    ..lineTo(l + 2 * s, b - s)
    ..lineTo(l + s, b - s)
    ..lineTo(l + s, b - 2 * s)
    ..lineTo(l, b - 2 * s)
    ..lineTo(l, t + 2 * s)
    ..lineTo(l + s, t + 2 * s)
    ..lineTo(l + s, t + s)
    ..lineTo(l + 2 * s, t + s)
    ..close();
}

void _paintPixelRing(Canvas canvas, Rect rect, double step, BorderSide side) {
  if (side.style == BorderStyle.none || side.width <= 0) return;
  // Trazo centrado dentro del rect: dibuja solo el contorno escalonado,
  // nunca rellena el interior (funciona igual en web y nativo).
  final w = side.width;
  canvas.drawPath(
    pixelRectPath(rect.deflate(w / 2), step),
    Paint()
      ..color = side.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeJoin = StrokeJoin.miter
      ..isAntiAlias = false,
  );
}

/// [OutlinedBorder] con esquinas pixeladas, para usar en el tema
/// (botones Material, cards, chips, diálogos, bottom sheets…).
class PixelBorder extends OutlinedBorder {
  const PixelBorder({super.side, this.step = 3});

  final double step;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      pixelRectPath(rect.deflate(side.width), step);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      pixelRectPath(rect, step);

  @override
  bool get preferPaintInterior => true;

  @override
  void paintInterior(Canvas canvas, Rect rect, Paint paint,
      {TextDirection? textDirection}) {
    canvas.drawPath(pixelRectPath(rect, step), paint..isAntiAlias = false);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) =>
      _paintPixelRing(canvas, rect, step, side);

  @override
  PixelBorder scale(double t) =>
      PixelBorder(side: side.scale(t), step: step * t);

  @override
  PixelBorder copyWith({BorderSide? side, double? step}) =>
      PixelBorder(side: side ?? this.side, step: step ?? this.step);

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is PixelBorder) {
      return PixelBorder(
        side: BorderSide.lerp(a.side, side, t),
        step: lerpDouble(a.step, step, t)!,
      );
    }
    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is PixelBorder) {
      return PixelBorder(
        side: BorderSide.lerp(side, b.side, t),
        step: lerpDouble(step, b.step, t)!,
      );
    }
    return super.lerpTo(b, t);
  }

  @override
  bool operator ==(Object other) =>
      other is PixelBorder && other.side == side && other.step == step;

  @override
  int get hashCode => Object.hash(side, step);
}

/// Borde pixelado para campos de texto (InputDecoration).
///
/// No es "outline": el label flota dentro del recuadro, como en una
/// ventana de diálogo de RPG, en vez de cortar el borde.
class PixelInputBorder extends InputBorder {
  const PixelInputBorder({super.borderSide, this.step = 3});

  final double step;

  @override
  bool get isOutline => false;

  @override
  PixelInputBorder copyWith({BorderSide? borderSide}) =>
      PixelInputBorder(borderSide: borderSide ?? this.borderSide, step: step);

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(borderSide.width);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      pixelRectPath(rect.deflate(borderSide.width), step);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      pixelRectPath(rect, step);

  @override
  bool get preferPaintInterior => true;

  @override
  void paintInterior(Canvas canvas, Rect rect, Paint paint,
      {TextDirection? textDirection}) {
    canvas.drawPath(pixelRectPath(rect, step), paint..isAntiAlias = false);
  }

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) =>
      _paintPixelRing(canvas, rect, step, borderSide);

  @override
  PixelInputBorder scale(double t) =>
      PixelInputBorder(borderSide: borderSide.scale(t), step: step * t);

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is PixelInputBorder) {
      return PixelInputBorder(
        borderSide: BorderSide.lerp(a.borderSide, borderSide, t),
        step: lerpDouble(a.step, step, t)!,
      );
    }
    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is PixelInputBorder) {
      return PixelInputBorder(
        borderSide: BorderSide.lerp(borderSide, b.borderSide, t),
        step: lerpDouble(step, b.step, t)!,
      );
    }
    return super.lerpTo(b, t);
  }

  @override
  bool operator ==(Object other) =>
      other is PixelInputBorder &&
      other.borderSide == borderSide &&
      other.step == step;

  @override
  int get hashCode => Object.hash(borderSide, step);
}
