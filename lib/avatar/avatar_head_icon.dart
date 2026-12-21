import 'dart:async';
import 'package:flutter/foundation.dart' show listEquals;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:bse/core/theme/pixel_theme.dart';
import 'avatar_directory.dart';
import 'avatar_model.dart';

/// Ícono pixel-art con la cabeza del avatar (cabeza, ojos, pelo, barba,
/// accesorios faciales, sombrero/casco), recortada del sprite de 64x64.
///
/// Por defecto se dibuja sin marco ni fondo (flotando). Si [config] es null
/// muestra la inicial de [fallbackName].
class AvatarHeadIcon extends StatelessWidget {
  const AvatarHeadIcon({
    super.key,
    required this.config,
    this.size = 32,
    this.fallbackName,
    this.framed = false,
  });

  final AvatarConfig? config;
  final double size;
  final String? fallbackName;
  final bool framed;

  @override
  Widget build(BuildContext context) {
    final border = framed ? (size / 16).clamp(1.0, 3.0).roundToDouble() : 0.0;
    final inner = size - border * 2;

    Widget content;
    final cfg = config;
    if (cfg == null) {
      final letter = (fallbackName ?? '').trim();
      content = Center(
        child: Text(
          letter.isEmpty ? '?' : letter.characters.first.toUpperCase(),
          style: PixelFonts.display(
              size: inner * 0.42, color: PixelColors.woodDark),
        ),
      );
    } else {
      content = _HeadSprite(
        layers: [
          cfg.head,
          cfg.eyes,
          cfg.hair,
          cfg.beards,
          cfg.facial,
          cfg.hat,
          cfg.helmet,
        ].whereType<String>().where((p) => p.isNotEmpty).toList(),
        size: inner,
      );
    }

    // Sin marco: la cabeza flota sobre lo que haya detrás.
    if (!framed) return SizedBox(width: size, height: size, child: content);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: PixelColors.parchmentLight,
        border: Border.all(color: PixelColors.woodDark, width: border),
      ),
      child: SizedBox(width: inner, height: inner, child: content),
    );
  }
}

/// Ícono de cabeza de cualquier usuario, buscando su avatar en Supabase
/// (profiles.avatar_config) con caché y pedidos agrupados.
class UserHeadIcon extends StatelessWidget {
  const UserHeadIcon({
    super.key,
    required this.userId,
    this.name,
    this.size = 32,
  });

  final String userId;
  final String? name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AvatarConfig?>(
      future: AvatarDirectory.get(userId),
      initialData: AvatarDirectory.peek(userId),
      builder: (context, snap) => AvatarHeadIcon(
        config: snap.data,
        size: size,
        fallbackName: name,
      ),
    );
  }
}

// ============================================================
// Render de la cabeza recortada a los píxeles visibles
// ============================================================

/// Celda de la hoja de sprites que usamos: columna 0, fila 2 (de frente).
const int _cellSize = 64;
const int _cellCol = 0;
const int _cellRow = 2;

class _Layer {
  _Layer(this.image, this.bounds);
  final ui.Image image;

  /// Píxeles no transparentes dentro de la celda (coordenadas 0..64), o null.
  final Rect? bounds;
}

/// Carga cada PNG una sola vez y mide sus píxeles visibles.
final Map<String, Future<_Layer>> _layerCache = {};

Future<_Layer> _loadLayer(String asset) {
  return _layerCache.putIfAbsent(asset, () async {
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final image = (await codec.getNextFrame()).image;
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    return _Layer(image, bytes == null ? null : _alphaBounds(image, bytes));
  });
}

Rect? _alphaBounds(ui.Image image, ByteData bytes) {
  final ox = _cellCol * _cellSize;
  final oy = _cellRow * _cellSize;
  if (ox + _cellSize > image.width || oy + _cellSize > image.height)
    return null;

  var minX = _cellSize, minY = _cellSize, maxX = -1, maxY = -1;
  for (var y = 0; y < _cellSize; y++) {
    final row = (oy + y) * image.width;
    for (var x = 0; x < _cellSize; x++) {
      final alpha = bytes.getUint8(((row + ox + x) * 4) + 3);
      if (alpha == 0) continue;
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
  }
  if (maxX < 0) return null;
  return Rect.fromLTRB(
    minX.toDouble(),
    minY.toDouble(),
    (maxX + 1).toDouble(),
    (maxY + 1).toDouble(),
  );
}

/// Dibuja las capas de la cabeza recortadas a la unión de sus píxeles
/// visibles y centradas en un cuadrado de [size], sin padding transparente.
class _HeadSprite extends StatefulWidget {
  const _HeadSprite({required this.layers, required this.size});

  final List<String> layers;
  final double size;

  @override
  State<_HeadSprite> createState() => _HeadSpriteState();
}

class _HeadSpriteState extends State<_HeadSprite> {
  List<_Layer>? _loaded;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _HeadSprite old) {
    super.didUpdateWidget(old);
    if (!listEquals(old.layers, widget.layers)) _load();
  }

  Future<void> _load() async {
    final wanted = widget.layers;
    final result = <_Layer>[];
    for (final asset in wanted) {
      try {
        result.add(await _loadLayer(asset));
      } catch (_) {
        // Asset faltante: lo salteamos.
      }
    }
    if (!mounted || !listEquals(wanted, widget.layers)) return;
    setState(() => _loaded = result);
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(widget.size),
      painter: _loaded == null ? null : _HeadPainter(_loaded!),
    );
  }
}

class _HeadPainter extends CustomPainter {
  _HeadPainter(this.layers);
  final List<_Layer> layers;

  @override
  void paint(Canvas canvas, Size size) {
    Rect? crop;
    for (final l in layers) {
      final b = l.bounds;
      if (b == null) continue;
      crop = crop == null ? b : crop.expandToInclude(b);
    }
    if (crop == null) return;

    // Cuadrado que contiene el recorte, centrado en él.
    final side = crop.width > crop.height ? crop.width : crop.height;
    final square =
        Rect.fromCenter(center: crop.center, width: side, height: side);
    final scale = size.width / side;

    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none;

    final cellOrigin = Offset(
      (_cellCol * _cellSize).toDouble(),
      (_cellRow * _cellSize).toDouble(),
    );

    for (final l in layers) {
      final b = l.bounds;
      if (b == null) continue;
      final src = b.shift(cellOrigin);
      final dst = Rect.fromLTRB(
        (b.left - square.left) * scale,
        (b.top - square.top) * scale,
        (b.right - square.left) * scale,
        (b.bottom - square.top) * scale,
      );
      canvas.drawImageRect(l.image, src, dst, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _HeadPainter old) =>
      !listEquals(old.layers, layers);
}
