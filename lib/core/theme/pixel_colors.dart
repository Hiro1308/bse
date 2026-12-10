import 'package:flutter/painting.dart';

/// Paleta de BSE: taberna RPG.
///
/// Madera para fondos y marcos, pergamino para el contenido,
/// oro para las acciones principales y "HP / hierbas" para estados.
abstract final class PixelColors {
  // ── Madera (de más oscura a más clara) ──────────────────────────
  static const woodDarkest = Color(0xFF1E120A);
  static const woodDark = Color(0xFF3B2314);
  static const wood = Color(0xFF5C3A21);
  static const woodLight = Color(0xFF7A4E2D);
  static const woodHighlight = Color(0xFF9C6B3F);

  // ── Pergamino ──────────────────────────────────────────────────
  static const parchmentLight = Color(0xFFFAF0D2);
  static const parchment = Color(0xFFF1DFB4);
  static const parchmentDark = Color(0xFFD8BD85);
  static const parchmentShade = Color(0xFFB89A62);

  // ── Tinta / texto ──────────────────────────────────────────────
  static const ink = Color(0xFF2A1A0E);
  static const inkMuted = Color(0xFF6B5138);

  /// Texto claro sobre madera.
  static const cream = Color(0xFFF7E8C4);

  // ── Metales ────────────────────────────────────────────────────
  static const goldLight = Color(0xFFFFDB7A);
  static const gold = Color(0xFFE8B84A);
  static const goldDark = Color(0xFFA8741C);
  static const iron = Color(0xFF8A8580);
  static const ironDark = Color(0xFF3E3B38);

  // ── Estados ────────────────────────────────────────────────────
  /// Rojo "HP": deudas, errores, acciones destructivas.
  static const hpLight = Color(0xFFD9604F);
  static const hp = Color(0xFFB8392B);
  static const hpDark = Color(0xFF7A2219);

  /// Verde "hierba": saldos a favor, confirmaciones.
  static const herbLight = Color(0xFF77B05A);
  static const herb = Color(0xFF4E8A3A);
  static const herbDark = Color(0xFF2F5A22);

  /// Sombra dura (sin blur).
  static const shadow = Color(0x99000000);
}
