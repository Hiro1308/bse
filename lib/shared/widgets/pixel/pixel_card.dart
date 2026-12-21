import 'package:material_ui/material_ui.dart';

import '../../../core/theme/pixel_colors.dart';
import '../../../core/theme/pixel_typography.dart';
import 'pixel_painters.dart';
import 'pixel_style.dart';

/// Panel estilo menú de RPG: marco biselado, sombra dura y,
/// opcionalmente, título, remaches y acción al tocarlo.
class PixelCard extends StatefulWidget {
  const PixelCard({
    super.key,
    required this.child,
    this.style = PixelStyle.parchment,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.onTap,
    this.onLongPress,
    this.shadow = 4,
    this.rivets = false,
    this.title,
    this.titleTrailing,
  });

  final Widget child;
  final PixelStyle style;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;

  /// Toque largo (por ejemplo, para un menú de opciones).
  final VoidCallback? onLongPress;

  /// Profundidad de la sombra dura.
  final double shadow;

  /// Remaches de hierro en las esquinas.
  final bool rivets;

  /// Título opcional con separador grabado.
  final String? title;
  final Widget? titleTrailing;

  @override
  State<PixelCard> createState() => _PixelCardState();
}

class _PixelCardState extends State<PixelCard> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (widget.onTap == null || _pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.style;
    final f = s.frame;
    final sink = _pressed ? (widget.shadow / 2).floorToDouble() : 0.0;

    Widget inner = widget.child;
    if (widget.title != null) {
      inner = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title!,
                  style: PixelFonts.title(size: 11, color: s.text),
                ),
              ),
              if (widget.titleTrailing != null) widget.titleTrailing!,
            ],
          ),
          const SizedBox(height: 8),
          PixelDivider(dark: s.borderDark, light: s.borderLight),
          const SizedBox(height: 12),
          widget.child,
        ],
      );
    }

    Widget card = Padding(
      padding: EdgeInsets.only(top: sink),
      child: CustomPaint(
        painter: PixelFramePainter(
          style: s,
          shadow: widget.shadow - sink,
          rivets: widget.rivets,
        ),
        child: Padding(
          padding: widget.padding.add(
            EdgeInsets.fromLTRB(f, f, f, f + widget.shadow - sink),
          ),
          child: DefaultTextStyle.merge(
            style: PixelFonts.body(color: s.text),
            child: IconTheme.merge(
              data: IconThemeData(color: s.text),
              child: inner,
            ),
          ),
        ),
      ),
    );

    if (widget.onTap != null) {
      card = MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Listener(
          onPointerDown: (_) => _setPressed(true),
          onPointerUp: (_) => _setPressed(false),
          onPointerCancel: (_) => _setPressed(false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            child: card,
          ),
        ),
      );
    }

    if (widget.margin != null) {
      card = Padding(padding: widget.margin!, child: card);
    }
    return card;
  }
}

/// Hueco hundido (bisel invertido) para valores, slots de inventario
/// o estadísticas.
class PixelSlot extends StatelessWidget {
  const PixelSlot({
    super.key,
    required this.child,
    this.style = PixelStyle.slot,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  });

  final Widget child;
  final PixelStyle style;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final f = style.frame;
    return CustomPaint(
      painter: PixelFramePainter(style: style),
      child: Padding(
        padding: padding.add(EdgeInsets.all(f)),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: style.text),
          child: child,
        ),
      ),
    );
  }
}

/// Línea grabada (sombra + luz) para separar secciones.
class PixelDivider extends StatelessWidget {
  const PixelDivider({
    super.key,
    this.dark = PixelColors.parchmentShade,
    this.light = PixelColors.parchmentLight,
  });

  final Color dark;
  final Color light;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(height: 2, color: dark),
        Container(height: 2, color: light),
      ],
    );
  }
}

/// Fila de lista para usar dentro de un [PixelCard]
/// (reemplaza a ListTile, que dibuja sobre el Material de abajo).
class PixelListTile extends StatelessWidget {
  const PixelListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.dense = false,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final color = DefaultTextStyle.of(context).style.color ?? PixelColors.ink;
    Widget row = Padding(
      padding: EdgeInsets.symmetric(vertical: dense ? 2 : 4),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: PixelFonts.body(size: dense ? 20 : 23, color: color),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: PixelFonts.body(
                      size: dense ? 17 : 19,
                      color: color.withValues(alpha: .7),
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ],
      ),
    );
    if (onTap != null) {
      row = MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: row,
        ),
      );
    }
    return row;
  }
}
