import 'package:material_ui/material_ui.dart';

/// Logo de Brownight Stake Equalizer (pixel art, 117x76).
///
/// Pasá [width] para ocupar un ancho dado (mantiene la proporción) o [scale]
/// para un múltiplo entero exacto. Siempre se dibuja sin suavizado.
class BseLogo extends StatelessWidget {
  const BseLogo({super.key, this.scale = 2, this.width});

  static const asset = 'assets/branding/logo.png';
  static const _w = 117.0, _h = 76.0;

  final int scale;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final w = width ?? _w * scale;
    return Semantics(
      label: 'Brownight Stake Equalizer',
      image: true,
      child: Image.asset(
        asset,
        width: w,
        height: w * _h / _w,
        fit: BoxFit.contain, // sin esto Flutter no agranda (scaleDown)
        filterQuality: FilterQuality.none,
      ),
    );
  }
}
