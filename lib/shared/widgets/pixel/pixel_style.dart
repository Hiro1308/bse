import 'package:flutter/painting.dart';
import 'package:flutter/foundation.dart';

import '../../../core/theme/pixel_colors.dart';

/// Propiedades visuales de un panel o botón pixel.
///
/// Cambiar los presets de acá cambia la estética de todos los
/// [PixelCard] / [PixelButton] de la app sin tocar cada widget.
@immutable
class PixelStyle {
  const PixelStyle({
    required this.bg,
    required this.borderLight,
    required this.borderDark,
    required this.text,
    required this.muted,
    this.outline = PixelColors.woodDarkest,
    this.border = 3,
    this.outlineWidth = 2,
    this.pixel = 3,
    this.grain,
  });

  /// Relleno principal.
  final Color bg;

  /// Bisel con luz (arriba / izquierda).
  final Color borderLight;

  /// Bisel en sombra (abajo / derecha).
  final Color borderDark;

  /// Contorno exterior.
  final Color outline;

  final Color text;
  final Color muted;

  /// Grosor del bisel.
  final double border;

  /// Grosor del contorno exterior.
  final double outlineWidth;

  /// Tamaño del escalón de las esquinas.
  final double pixel;

  /// Color de las vetas de madera (null = sin vetas).
  final Color? grain;

  /// Espacio que ocupa el marco completo (contorno + bisel).
  double get frame => outlineWidth + border;

  // ── Presets ────────────────────────────────────────────────────

  /// Pergamino: el panel de contenido por defecto.
  static const parchment = PixelStyle(
    bg: PixelColors.parchment,
    borderLight: PixelColors.parchmentLight,
    borderDark: PixelColors.parchmentShade,
    text: PixelColors.ink,
    muted: PixelColors.inkMuted,
  );

  /// Tabla de madera con vetas.
  static const wood = PixelStyle(
    bg: PixelColors.wood,
    borderLight: PixelColors.woodHighlight,
    borderDark: PixelColors.woodDark,
    text: PixelColors.cream,
    muted: PixelColors.parchmentDark,
    grain: PixelColors.woodDark,
  );

  /// Oro: acción principal.
  static const gold = PixelStyle(
    bg: PixelColors.gold,
    borderLight: PixelColors.goldLight,
    borderDark: PixelColors.goldDark,
    text: PixelColors.ink,
    muted: PixelColors.inkMuted,
  );

  /// Rojo: acciones destructivas y errores.
  static const danger = PixelStyle(
    bg: PixelColors.hp,
    borderLight: PixelColors.hpLight,
    borderDark: PixelColors.hpDark,
    text: PixelColors.cream,
    muted: PixelColors.parchment,
  );

  /// Verde: confirmaciones.
  static const herb = PixelStyle(
    bg: PixelColors.herb,
    borderLight: PixelColors.herbLight,
    borderDark: PixelColors.herbDark,
    text: PixelColors.cream,
    muted: PixelColors.parchment,
  );

  /// Hueco hundido (valores, slots de inventario): bisel invertido.
  static const slot = PixelStyle(
    bg: PixelColors.parchmentDark,
    borderLight: PixelColors.parchmentShade,
    borderDark: PixelColors.parchmentLight,
    text: PixelColors.ink,
    muted: PixelColors.inkMuted,
    outline: PixelColors.wood,
    border: 2,
    pixel: 2,
  );

  /// Estado deshabilitado.
  static const disabled = PixelStyle(
    bg: PixelColors.parchmentShade,
    borderLight: PixelColors.parchmentDark,
    borderDark: Color(0xFF9C8250),
    text: PixelColors.inkMuted,
    muted: PixelColors.inkMuted,
  );

  PixelStyle copyWith({
    Color? bg,
    Color? borderLight,
    Color? borderDark,
    Color? outline,
    Color? text,
    Color? muted,
    double? border,
    double? outlineWidth,
    double? pixel,
    Color? grain,
  }) =>
      PixelStyle(
        bg: bg ?? this.bg,
        borderLight: borderLight ?? this.borderLight,
        borderDark: borderDark ?? this.borderDark,
        outline: outline ?? this.outline,
        text: text ?? this.text,
        muted: muted ?? this.muted,
        border: border ?? this.border,
        outlineWidth: outlineWidth ?? this.outlineWidth,
        pixel: pixel ?? this.pixel,
        grain: grain ?? this.grain,
      );

  /// Versión iluminada (hover).
  PixelStyle lighter([double amount = .12]) => copyWith(
        bg: Color.lerp(bg, const Color(0xFFFFFFFF), amount),
        borderLight: Color.lerp(borderLight, const Color(0xFFFFFFFF), amount),
      );

  @override
  bool operator ==(Object other) =>
      other is PixelStyle &&
      other.bg == bg &&
      other.borderLight == borderLight &&
      other.borderDark == borderDark &&
      other.outline == outline &&
      other.text == text &&
      other.muted == muted &&
      other.border == border &&
      other.outlineWidth == outlineWidth &&
      other.pixel == pixel &&
      other.grain == grain;

  @override
  int get hashCode => Object.hash(bg, borderLight, borderDark, outline, text,
      muted, border, outlineWidth, pixel, grain);
}
