import 'package:material_ui/material_ui.dart';

import '../../../core/theme/pixel_colors.dart';
import '../../../core/theme/pixel_typography.dart';
import 'pixel_card.dart';
import 'pixel_glyph.dart';
import 'pixel_style.dart';

/// Indicador de carga: tres bloques que saltan por turnos
/// (animación discreta, por cuadros, sin interpolación suave).
class PixelLoader extends StatefulWidget {
  const PixelLoader({super.key, this.size = 8, this.color, this.label});

  final double size;
  final Color? color;
  final String? label;

  @override
  State<PixelLoader> createState() => _PixelLoaderState();
}

class _PixelLoaderState extends State<PixelLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? PixelColors.gold;
    final s = widget.size;
    final dots = AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final frame = (_c.value * 4).floor();
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: s / 2),
                child: Transform.translate(
                  offset: Offset(0, i == frame ? -s / 2 : 0),
                  child: Container(
                    width: s,
                    height: s,
                    decoration: BoxDecoration(
                      color: color,
                      border: Border.all(
                        color: PixelColors.woodDarkest,
                        width: s > 6 ? 2 : 1,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );

    if (widget.label == null) {
      return Padding(padding: EdgeInsets.only(top: s / 2), child: dots);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(padding: EdgeInsets.only(top: s / 2), child: dots),
        const SizedBox(height: 12),
        Text(
          widget.label!,
          style: PixelFonts.body(size: 22, color: PixelColors.cream),
        ),
      ],
    );
  }
}

enum PixelNoticeKind { info, success, error }

/// Cuadro de mensaje (como un diálogo de RPG) para errores,
/// confirmaciones o estados vacíos.
class PixelNotice extends StatelessWidget {
  const PixelNotice(
    this.text, {
    super.key,
    this.kind = PixelNoticeKind.info,
    this.margin,
  });

  final String text;
  final PixelNoticeKind kind;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final (style, glyph) = switch (kind) {
      PixelNoticeKind.error => (PixelStyle.danger, PixelGlyphs.bang),
      PixelNoticeKind.success => (PixelStyle.herb, PixelGlyphs.check),
      PixelNoticeKind.info => (PixelStyle.wood, PixelGlyphs.arrowRight),
    };
    return PixelCard(
      style: style,
      shadow: 3,
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          PixelGlyph(glyph, size: 14, color: style.text),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: PixelFonts.body(size: 21, color: style.text)),
          ),
        ],
      ),
    );
  }
}

/// Estado de carga centrado para pantallas completas.
class PixelLoadingView extends StatelessWidget {
  const PixelLoadingView({super.key, this.label = 'Cargando…'});

  final String label;

  @override
  Widget build(BuildContext context) =>
      Center(child: PixelLoader(label: label));
}
