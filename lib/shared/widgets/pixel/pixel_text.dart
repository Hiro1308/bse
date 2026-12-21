import 'package:material_ui/material_ui.dart';

import '../../../core/theme/pixel_colors.dart';
import '../../../core/theme/pixel_typography.dart';
import 'pixel_button.dart';
import 'pixel_card.dart';
import 'pixel_glyph.dart';
import 'pixel_style.dart';

/// Título de sección sobre el fondo de madera:  ◆ GASTOS ─────────
class PixelSectionTitle extends StatelessWidget {
  const PixelSectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      child: Row(
        children: [
          const PixelGlyph(PixelGlyphs.diamond,
              size: 10, color: PixelColors.goldLight),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              text.toUpperCase(),
              style: PixelFonts.title(
                size: 11,
                color: PixelColors.goldLight,
                shadow: true,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(height: 2, color: PixelColors.goldDark),
                Container(height: 2, color: PixelColors.woodDarkest),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ],
      ),
    );
  }
}

/// Recuadro de estadística (etiqueta + valor), como en una hoja de
/// personaje.
class PixelStatTile extends StatelessWidget {
  const PixelStatTile({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return PixelSlot(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: PixelFonts.body(size: 19, color: PixelColors.inkMuted)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: PixelFonts.display(
                size: 11,
                color: valueColor ?? PixelColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Grupo de opciones excluyentes hecho con [PixelButton]s
/// (la opción elegida queda "hundida" y dorada).
class PixelSegmented<T> extends StatelessWidget {
  const PixelSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.expand = true,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T>? onChanged;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < options.length; i++) {
      final (value, label) = options[i];
      final isSel = value == selected;
      Widget b = PixelButton(
        label: label,
        style: isSel ? PixelStyle.gold : PixelStyle.parchment,
        selected: isSel,
        depth: 3,
        textSize: 8,
        expand: expand,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        onPressed: onChanged == null ? null : () => onChanged!(value),
      );
      if (i > 0) b = Padding(padding: const EdgeInsets.only(left: 6), child: b);
      children.add(expand ? Expanded(child: b) : b);
    }
    return Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: children,
    );
  }
}
