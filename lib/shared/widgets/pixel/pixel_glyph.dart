import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/theme/pixel_colors.dart';

/// Ícono pixel definido como mapa de bits (`#` = pixel encendido).
///
/// Toma el color de [IconTheme] o del texto si no se indica [color].
class PixelGlyph extends StatelessWidget {
  const PixelGlyph(this.rows, {super.key, this.size = 16, this.color});

  final List<String> rows;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ??
        IconTheme.of(context).color ??
        DefaultTextStyle.of(context).style.color ??
        PixelColors.ink;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _GlyphPainter(rows, c)),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.rows, this.color);

  final List<String> rows;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (rows.isEmpty) return;
    final cols = rows.map((r) => r.length).reduce(math.max);
    final n = math.max(cols, rows.length);
    final unit = size.width / n;
    final dx = (size.width - cols * unit) / 2;
    final dy = (size.height - rows.length * unit) / 2;
    final p = Paint()
      ..color = color
      ..isAntiAlias = false;
    for (var y = 0; y < rows.length; y++) {
      final row = rows[y];
      for (var x = 0; x < row.length; x++) {
        if (row.codeUnitAt(x) != 0x23) continue; // '#'
        canvas.drawRect(
          Rect.fromLTWH(dx + x * unit, dy + y * unit, unit + .25, unit + .25),
          p,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.color != color || !identical(old.rows, rows);
}

/// Glifos de la UI.
abstract final class PixelGlyphs {
  static const arrowLeft = [
    '...#',
    '..##',
    '.###',
    '####',
    '.###',
    '..##',
    '...#',
  ];

  static const arrowRight = [
    '#...',
    '##..',
    '###.',
    '####',
    '###.',
    '##..',
    '#...',
  ];

  static const back = [
    '...#....',
    '..##....',
    '.#######',
    '########',
    '.#######',
    '..##....',
    '...#....',
  ];

  static const close = [
    '##...##',
    '###.###',
    '.#####.',
    '..###..',
    '.#####.',
    '###.###',
    '##...##',
  ];

  static const plus = [
    '..##..',
    '..##..',
    '######',
    '######',
    '..##..',
    '..##..',
  ];

  static const check = [
    '.......#',
    '......##',
    '#....##.',
    '##..##..',
    '.####...',
    '..##....',
  ];

  static const diamond = [
    '..#..',
    '.###.',
    '#####',
    '.###.',
    '..#..',
  ];

  static const bang = [
    '.##.',
    '.##.',
    '.##.',
    '.##.',
    '....',
    '.##.',
  ];

  static const chevronDown = [
    '#.....#',
    '##...##',
    '.##.##.',
    '..###..',
    '...#...',
  ];

  static const chevronUp = [
    '...#...',
    '..###..',
    '.##.##.',
    '##...##',
    '#.....#',
  ];

  static const info = [
    '.##.',
    '.##.',
    '....',
    '###.',
    '.##.',
    '.##.',
    '.##.',
    '####',
  ];

  // ---------- Acciones ----------

  /// Disquete (guardar).
  static const save = [
    '#########.',
    '#.#####.##',
    '#.#####.##',
    '#.###...##',
    '#........#',
    '#.######.#',
    '#.#....#.#',
    '#.######.#',
    '#.#....#.#',
    '##########',
  ];

  /// Dos hojas superpuestas (copiar).
  static const copy = [
    '######....',
    '#....#....',
    '#..#######',
    '#..#.....#',
    '#..#.....#',
    '####.....#',
    '...#.....#',
    '...#.....#',
    '...#.....#',
    '...#######',
  ];

  /// Moneda (cuentas de banco).
  static const coin = [
    '..######..',
    '.##....##.',
    '##..##..##',
    '#..####..#',
    '#..##....#',
    '#...###..#',
    '#.....##.#',
    '##.####.##',
    '.##.##.##.',
    '..######..',
  ];

  /// Pluma (editar).
  static const edit = [
    '.......##.',
    '......####',
    '.....#.###',
    '....###.#.',
    '...#####..',
    '..#####...',
    '.#####....',
    '.###......',
    '##........',
    '#.........',
  ];

  /// Tacho (borrar).
  static const trash = [
    '...###...',
    '#########',
    '.........',
    '.#######.',
    '.#.#.#.#.',
    '.#.#.#.#.',
    '.#.#.#.#.',
    '.#.#.#.#.',
    '.#.#.#.#.',
    '.#######.',
  ];

  /// Cofre (archivar).
  static const chest = [
    '.########.',
    '#........#',
    '#........#',
    '##########',
    '#...##...#',
    '#...##...#',
    '#........#',
    '#........#',
    '##########',
  ];

  /// Flechas en círculo (actualizar).
  static const refresh = [
    '...####.#.',
    '..#....##.',
    '.#....###.',
    '#.........',
    '#.........',
    '.........#',
    '.........#',
    '.###....#.',
    '.##....#..',
    '.#.####...',
  ];

  /// Lupa (buscar).
  static const search = [
    '..####....',
    '.#....#...',
    '#......#..',
    '#......#..',
    '#......#..',
    '#......#..',
    '.#....#...',
    '..#####...',
    '......###.',
    '.......###',
  ];

  /// Puerta con flecha saliendo (salir).
  static const logout = [
    '#####......',
    '#...#......',
    '#...#...#..',
    '#...#...##.',
    '#..########',
    '#..########',
    '#...#...##.',
    '#...#...#..',
    '#...#......',
    '#####......',
  ];

  // ---------- Personas ----------

  /// Silueta de persona.
  static const person = [
    '...###...',
    '..#####..',
    '..#####..',
    '..#####..',
    '...###...',
    '.........',
    '.#######.',
    '#########',
    '#########',
    '#########',
  ];

  /// Persona con "+" (agregar miembro).
  static const personAdd = [
    '..###.......',
    '.#####......',
    '.#####...#..',
    '.#####...#..',
    '..###..#####',
    '.........#..',
    '#######..#..',
    '########....',
    '########....',
    '########....',
  ];

  /// Dos personas (amigos).
  static const friends = [
    '..##....##..',
    '.####..####.',
    '.####..####.',
    '..##....##..',
    '............',
    '.####..####.',
    '############',
    '############',
    '############',
  ];

  /// Yelmo de caballero (tu perfil / personaje).
  static const helmet = [
    '...####...',
    '..######..',
    '.########.',
    '##########',
    '#........#',
    '####..####',
    '####..####',
    '####..####',
    '##########',
    '.########.',
    '..######..',
  ];

  /// Corona (dueño del grupo).
  static const crown = [
    '#....#....#',
    '##..###..##',
    '###.###.###',
    '###########',
    '###########',
    '#.#.#.#.#.#',
    '###########',
  ];

  /// Escudo (grupo).
  static const shield = [
    '##########',
    '#........#',
    '#.######.#',
    '#.######.#',
    '#.######.#',
    '#.######.#',
    '#..####..#',
    '.#..##..#.',
    '..#....#..',
    '...#..#...',
    '....##....',
  ];

  // ---------- Campos ----------

  /// Sobre (email).
  static const mail = [
    '###########',
    '##.......##',
    '#.#.....#.#',
    '#..#...#..#',
    '#...###...#',
    '#.........#',
    '#.........#',
    '###########',
  ];

  /// Candado (contraseña).
  static const lock = [
    '..#####..',
    '.##...##.',
    '.#.....#.',
    '.#.....#.',
    '#########',
    '#########',
    '####.####',
    '####.####',
    '#########',
    '#########',
  ];

  /// Calendario (fecha).
  static const calendar = [
    '.#.......#.',
    '###########',
    '###########',
    '#.........#',
    '#.#.#.#.#.#',
    '#.........#',
    '#.#.#.#.#.#',
    '#.........#',
    '#.#.#.....#',
    '###########',
  ];

  /// Torta (cumpleaños).
  static const cake = [
    '..#..#..#.',
    '..#..#..#.',
    '..#..#..#.',
    '##########',
    '#........#',
    '#.#.##.#.#',
    '##########',
    '#........#',
    '#........#',
    '##########',
  ];
}

/// Glifo para `prefixIcon` / `suffixIcon` de un campo de texto: toma el color
/// del tema del campo (normal / enfocado / error).
class PixelFieldIcon extends StatelessWidget {
  const PixelFieldIcon(this.rows, {super.key, this.size = 18});

  final List<String> rows;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: PixelGlyph(rows, size: size),
      ),
    );
  }
}
