import 'package:material_ui/material_ui.dart';

import '../../../core/theme/pixel_typography.dart';
import 'pixel_button.dart';
import 'pixel_card.dart';
import 'pixel_glyph.dart';
import 'pixel_style.dart';

/// Selector circular `<  valor  >` con contador y botón opcional para
/// quitar el elemento (X).
///
/// Si se pasa [onTap], tocar el valor abre un picker (ej. Body).
class PixelCycleControl extends StatelessWidget {
  const PixelCycleControl({
    super.key,
    required this.label,
    required this.value,
    required this.countText,
    required this.onPrev,
    required this.onNext,
    this.onTap,
    this.showClear = false,
    this.onClear,
    this.style = PixelStyle.parchment,
  });

  final String label;
  final String value;
  final String countText;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final VoidCallback? onTap;
  final bool showClear;
  final VoidCallback? onClear;

  /// Estilo del panel que lo contiene (define colores de texto).
  final PixelStyle style;

  @override
  Widget build(BuildContext context) {
    Widget valueSlot = PixelSlot(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Sin valor: el contador ocupa el lugar principal.
          if (value.isEmpty)
            Text(
              countText,
              textAlign: TextAlign.center,
              style: PixelFonts.body(size: 22),
            )
          else ...[
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: PixelFonts.body(size: 22),
            ),
            Text(
              countText,
              textAlign: TextAlign.center,
              style: PixelFonts.display(size: 7, color: style.muted),
            ),
          ],
        ],
      ),
    );

    if (onTap != null) {
      valueSlot = MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(onTap: onTap, child: valueSlot),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          textAlign: TextAlign.center,
          style: PixelFonts.display(size: 8, color: style.muted),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Contrapeso invisible del botón "quitar" para que flechas y
            // valor queden centrados igual haya X o no.
            if (showClear) const SizedBox(width: 38 + 8),
            PixelIconButton(
              glyph: PixelGlyphs.arrowLeft,
              onPressed: onPrev,
              tooltip: 'Anterior',
              repeatOnHold: true,
              size: 38,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 110, maxWidth: 180),
                child: valueSlot,
              ),
            ),
            const SizedBox(width: 8),
            PixelIconButton(
              glyph: PixelGlyphs.arrowRight,
              onPressed: onNext,
              tooltip: 'Siguiente',
              repeatOnHold: true,
              size: 38,
            ),
            if (showClear) ...[
              const SizedBox(width: 8),
              PixelIconButton(
                glyph: PixelGlyphs.close,
                onPressed: onClear,
                tooltip: 'Quitar',
                style: PixelStyle.danger,
                size: 38,
              ),
            ],
          ],
        ),
      ],
    );
  }
}
