import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/pixel_colors.dart';
import '../../../core/theme/pixel_typography.dart';
import 'pixel_feedback.dart';
import 'pixel_glyph.dart';
import 'pixel_painters.dart';
import 'pixel_style.dart';

/// Botón estilo videojuego: bloque biselado con sombra dura que
/// "se hunde" al presionarlo.
///
/// Soporta texto, ícono Material o glifo pixel, estado deshabilitado
/// (`onPressed: null`), carga, hover, foco por teclado y tooltip.
class PixelButton extends StatefulWidget {
  const PixelButton({
    super.key,
    this.label,
    this.icon,
    this.glyph,
    required this.onPressed,
    this.style = PixelStyle.gold,
    this.loading = false,
    this.expand = false,
    this.selected = false,
    this.depth = 4,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    this.textSize = 10,
    this.tooltip,
    this.child,
    this.repeatOnHold = false,
  });

  final String? label;
  final IconData? icon;
  final List<String>? glyph;
  final VoidCallback? onPressed;
  final PixelStyle style;
  final bool loading;

  /// Ocupa todo el ancho disponible.
  final bool expand;

  /// Se dibuja hundido (para toggles / segmentados).
  final bool selected;

  /// Altura de la sombra / recorrido al presionar.
  final double depth;
  final EdgeInsetsGeometry padding;
  final double textSize;
  final String? tooltip;

  /// Si se mantiene apretado, repite [onPressed] cada vez más rápido
  /// (para pasar muchas opciones sin tocar 80 veces).
  final bool repeatOnHold;

  /// Contenido custom (reemplaza label/icon/glyph).
  final Widget? child;

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _pressed = false;
  bool _hover = false;
  bool _focus = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  // Repetición al mantener apretado.
  static const _holdDelay = Duration(milliseconds: 350);
  Timer? _holdTimer;
  int _repeats = 0;
  bool _repeated = false;

  void _setPressed(bool v) {
    if (!_enabled || _pressed == v) return;
    setState(() => _pressed = v);
  }

  void _activate() {
    if (!_enabled) return;
    // Si ya se repitió mientras estaba apretado, soltar no suma otro paso.
    if (_repeated) {
      _repeated = false;
      return;
    }
    HapticFeedback.selectionClick();
    widget.onPressed!();
  }

  void _startHold() {
    if (!widget.repeatOnHold || !_enabled) return;
    _stopHold();
    _repeated = false;
    _repeats = 0;
    _holdTimer = Timer(_holdDelay, _tick);
  }

  void _tick() {
    if (!mounted || !_enabled || !_pressed) return _stopHold();
    _repeated = true;
    _repeats++;
    widget.onPressed!();
    if (_repeats % 5 == 0) HapticFeedback.selectionClick();
    // Arranca a ~8 por segundo y acelera hasta ~25 por segundo.
    final ms = _repeats < 8 ? 120 : (_repeats < 20 ? 70 : 40);
    _holdTimer = Timer(Duration(milliseconds: ms), _tick);
  }

  void _stopHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
  }

  @override
  void dispose() {
    _stopHold();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var s = widget.onPressed == null ? PixelStyle.disabled : widget.style;
    if (_hover && _enabled) s = s.lighter();
    if (_focus) s = s.copyWith(outline: PixelColors.goldLight);

    final depth = widget.depth;
    final sink = (_pressed || widget.selected) && widget.onPressed != null
        ? depth
        : 0.0;
    final f = s.frame;
    final fg = s.text;

    Widget content;
    if (widget.loading) {
      content = PixelLoader(size: 5, color: fg);
    } else if (widget.child != null) {
      content = widget.child!;
    } else {
      final hasLead = widget.icon != null || widget.glyph != null;
      content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.icon != null) Icon(widget.icon, size: 18, color: fg),
          if (widget.glyph != null)
            PixelGlyph(widget.glyph!, size: 14, color: fg),
          if (hasLead && widget.label != null) const SizedBox(width: 10),
          if (widget.label != null)
            Flexible(
              child: Text(
                widget.label!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: PixelFonts.button(size: widget.textSize, color: fg),
              ),
            ),
        ],
      );
    }

    content = IconTheme.merge(
      data: IconThemeData(color: fg, size: 18),
      child: DefaultTextStyle.merge(
        style: PixelFonts.button(size: widget.textSize, color: fg),
        child: content,
      ),
    );

    Widget btn = Padding(
      padding: EdgeInsets.only(top: sink),
      child: CustomPaint(
        painter: PixelFramePainter(style: s, shadow: depth - sink),
        child: Padding(
          padding: widget.padding.add(
            EdgeInsets.fromLTRB(f, f, f, f + depth - sink),
          ),
          child: widget.expand ? Center(child: content) : content,
        ),
      ),
    );

    btn = FocusableActionDetector(
      enabled: _enabled,
      mouseCursor:
          _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onShowHoverHighlight: (v) => setState(() => _hover = v),
      onShowFocusHighlight: (v) => setState(() => _focus = v),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _activate();
            return null;
          },
        ),
      },
      child: Listener(
        onPointerDown: (_) {
          _setPressed(true);
          _startHold();
        },
        onPointerUp: (_) {
          _setPressed(false);
          _stopHold();
        },
        onPointerCancel: (_) {
          _setPressed(false);
          _stopHold();
          _repeated = false;
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _enabled ? _activate : null,
          child: btn,
        ),
      ),
    );

    btn = Semantics(
      button: true,
      enabled: _enabled,
      selected: widget.selected,
      label: widget.label == null ? widget.tooltip : null,
      child: btn,
    );

    // Con repetición, mantener apretado no debe abrir el tooltip.
    if (widget.tooltip != null && !widget.repeatOnHold) {
      btn = Tooltip(message: widget.tooltip!, child: btn);
    }
    if (widget.expand) {
      btn = SizedBox(width: double.infinity, child: btn);
    }
    return btn;
  }
}

/// Botón cuadrado con un ícono o glifo pixel (flechas, cerrar, acciones
/// de la barra superior…).
class PixelIconButton extends StatelessWidget {
  const PixelIconButton({
    super.key,
    this.icon,
    this.glyph,
    required this.onPressed,
    this.tooltip,
    this.style = PixelStyle.wood,
    this.size = 40,
    this.depth = 3,
    this.repeatOnHold = false,
  }) : assert(icon != null || glyph != null);

  final IconData? icon;
  final List<String>? glyph;
  final VoidCallback? onPressed;
  final String? tooltip;
  final PixelStyle style;
  final double size;
  final double depth;
  final bool repeatOnHold;

  @override
  Widget build(BuildContext context) {
    final inner = size - depth - style.frame * 2;
    return SizedBox(
      width: size,
      height: size,
      child: PixelButton(
        onPressed: onPressed,
        tooltip: tooltip,
        style: style,
        depth: depth,
        padding: EdgeInsets.zero,
        expand: true,
        repeatOnHold: repeatOnHold,
        child: glyph != null
            ? PixelGlyph(glyph!, size: inner * .55)
            : Icon(icon, size: inner * .7),
      ),
    );
  }
}
