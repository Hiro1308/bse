import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'pixel_colors.dart';

/// Tipografías pixel de BSE.
///
/// - **Press Start 2P** (`display`): títulos, botones y etiquetas cortas.
///   Es muy ancha: usarla en tamaños chicos (8–16).
/// - **VT323** (`body`): texto corrido. Se lee bien en tamaños grandes (18–24).
abstract final class PixelFonts {
  static const _displayFamily = 'Press Start 2P';
  static const _bodyFamily = 'VT323';

  /// Sombra dura de 2px, sin desenfoque.
  static const hardShadow = [
    Shadow(offset: Offset(2, 2), color: Color(0xFF000000)),
  ];

  static TextStyle display({
    double size = 12,
    Color color = PixelColors.ink,
    List<Shadow>? shadows,
    double height = 1.5,
  }) =>
      GoogleFonts.getFont(
        _displayFamily,
        fontSize: size,
        color: color,
        height: height,
        shadows: shadows,
      );

  static TextStyle body({
    double size = 22,
    Color color = PixelColors.ink,
    double height = 1.1,
  }) =>
      GoogleFonts.getFont(
        _bodyFamily,
        fontSize: size,
        color: color,
        height: height,
      );

  /// Título de sección / card.
  static TextStyle title({
    double size = 12,
    Color color = PixelColors.ink,
    bool shadow = false,
  }) =>
      display(size: size, color: color, shadows: shadow ? hardShadow : null);

  /// Texto de botones.
  static TextStyle button({double size = 10, Color color = PixelColors.ink}) =>
      display(size: size, color: color, height: 1.2);

  static TextTheme textTheme(Color c) => TextTheme(
        displayLarge: display(size: 28, color: c),
        displayMedium: display(size: 24, color: c),
        displaySmall: display(size: 20, color: c),
        headlineLarge: display(size: 20, color: c),
        headlineMedium: display(size: 16, color: c),
        headlineSmall: display(size: 14, color: c),
        titleLarge: display(size: 13, color: c),
        titleMedium: display(size: 11, color: c),
        titleSmall: display(size: 9, color: c),
        bodyLarge: body(size: 24, color: c),
        bodyMedium: body(size: 22, color: c),
        bodySmall: body(size: 19, color: c),
        labelLarge: button(color: c),
        labelMedium: body(size: 19, color: c),
        labelSmall: body(size: 17, color: c),
      );
}
