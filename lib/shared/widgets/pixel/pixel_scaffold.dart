import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/pixel_colors.dart';
import '../../../core/theme/pixel_typography.dart';
import 'pixel_background.dart';
import 'pixel_button.dart';
import 'pixel_glyph.dart';

/// Scaffold base de BSE: barra superior de madera con borde dorado,
/// fondo de tablas y barra inferior opcional.
class PixelScaffold extends StatelessWidget {
  const PixelScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.leadingActions = const [],
    this.floatingActionButton,
    this.bottomBar,
    this.showBack,
  });

  final String title;
  final Widget body;
  final List<Widget> actions;

  /// Botones a la izquierda del título (después del "volver", si hay).
  final List<Widget> leadingActions;
  final Widget? floatingActionButton;

  /// Contenido fijo abajo (ej. botón Guardar).
  final Widget? bottomBar;

  /// Por defecto se muestra si hay una ruta anterior.
  final bool? showBack;

  @override
  Widget build(BuildContext context) {
    // Se pregunta a ESTA ruta si tiene una anterior (y no al Navigator en
    // general): así el "volver" no queda pegado en la pantalla de inicio
    // cuando se reconstruye mientras hay otra pantalla encima.
    final canPop =
        showBack ?? (ModalRoute.of(context)?.impliesAppBarDismissal ?? false);
    return Scaffold(
      backgroundColor: PixelColors.woodDarkest,
      appBar: PixelAppBar(
        title: title,
        actions: actions,
        leading: [
          if (canPop)
            PixelIconButton(
              glyph: PixelGlyphs.back,
              tooltip: 'Volver',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ...leadingActions,
        ],
      ),
      floatingActionButton: floatingActionButton,
      body: PixelWoodBackground(child: body),
      bottomNavigationBar:
          bottomBar == null ? null : PixelBottomBar(child: bottomBar!),
    );
  }
}

/// Barra superior: tabla de madera oscura con remate dorado.
class PixelAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PixelAppBar({
    super.key,
    required this.title,
    this.leading = const [],
    this.actions = const [],
  });

  final String title;

  /// Botones a la izquierda del título.
  final List<Widget> leading;

  /// Botones a la derecha del título.
  final List<Widget> actions;

  static const _height = 68.0;
  static const _trim = 5.0;
  static const _slot = 46.0;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  Widget build(BuildContext context) {
    final sideCount = math.max(actions.length, leading.length);
    final sidePad = 12 + sideCount * _slot;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: CustomPaint(
        painter: _AppBarPainter(),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: _height,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, _trim),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: sidePad - 10),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        title,
                        maxLines: 1,
                        style: PixelFonts.title(
                          size: 13,
                          color: PixelColors.cream,
                          shadow: true,
                        ),
                      ),
                    ),
                  ),
                  if (leading.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _ButtonRow(leading),
                    ),
                  if (actions.isNotEmpty)
                    Align(
                      alignment: Alignment.centerRight,
                      child: _ButtonRow(actions),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ButtonRow extends StatelessWidget {
  const _ButtonRow(this.children);
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          children[i],
        ],
      ],
    );
  }
}

class _AppBarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, p..color = PixelColors.woodDark);

    final rnd = math.Random(3);
    p.color = PixelColors.woodDarkest.withValues(alpha: .45);
    for (var y = 4.0; y < h - 8; y += 6 + rnd.nextInt(6)) {
      var x = rnd.nextDouble() * 30;
      while (x < size.width) {
        final len = 20 + rnd.nextDouble() * 70;
        canvas.drawRect(Rect.fromLTWH(x.floorToDouble(), y, len, 2), p);
        x += len + 20 + rnd.nextDouble() * 50;
      }
    }

    // Remate: oro + sombra
    canvas.drawRect(
        Rect.fromLTWH(0, h - 5, size.width, 2), p..color = PixelColors.gold);
    canvas.drawRect(Rect.fromLTWH(0, h - 3, size.width, 3),
        p..color = PixelColors.woodDarkest);
  }

  @override
  bool shouldRepaint(_AppBarPainter old) => false;
}

/// Barra inferior de madera con remate dorado arriba.
class PixelBottomBar extends StatelessWidget {
  const PixelBottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(height: 3, color: PixelColors.woodDarkest),
        Container(height: 2, color: PixelColors.gold),
        Container(
          color: PixelColors.woodDark,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: SafeArea(top: false, child: child),
        ),
      ],
    );
  }
}
