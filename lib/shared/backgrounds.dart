/// Fondos pixel-art (128x128) generados con `node tool/backgrounds/generate.js`.
///
/// Usalos con `filterQuality: FilterQuality.none` para que no se vean borrosos:
/// ```dart
/// Image.asset(PixelBackground.castle.path,
///     fit: BoxFit.cover, filterQuality: FilterQuality.none)
/// ```
enum PixelBackground {
  castle('castle', 'Castillo'),
  sunsetField('sunset_field', 'Atardecer en el pastizal'),
  garage('garage', 'Taller mecánico'),
  forest('forest', 'Bosque'),
  tavern('tavern', 'Taberna'),
  beach('beach', 'Playa'),
  snowyMountains('snowy_mountains', 'Montañas nevadas'),
  dungeon('dungeon', 'Mazmorra'),
  villageNight('village_night', 'Pueblo de noche'),
  crystalCave('crystal_cave', 'Cueva de cristales');

  const PixelBackground(this.id, this.label);

  final String id;
  final String label;

  String get path => 'assets/backgrounds/$id.png';

  static PixelBackground? fromId(String? id) {
    for (final b in values) {
      if (b.id == id) return b;
    }
    return null;
  }
}
