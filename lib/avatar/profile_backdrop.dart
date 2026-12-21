import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bse/shared/backgrounds.dart';

/// Fondo detrás del personaje. Solo se usa en el perfil y en el editor.
/// Sin fondo elegido es blanco.
class ProfileBackdrop extends StatelessWidget {
  const ProfileBackdrop(
      {super.key, required this.background, required this.child});

  final PixelBackground? background;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bg = background;
    return Stack(
      children: [
        Positioned.fill(
          child: bg == null
              ? const ColoredBox(color: Colors.white)
              : Image.asset(
                  bg.path,
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.none,
                  gaplessPlayback: true,
                ),
        ),
        child,
      ],
    );
  }
}

/// Copia local del fondo elegido (para mostrarlo sin red).
class ProfileBackgroundStorage {
  static const _key = 'bse_profile_background';

  static Future<PixelBackground?> load() async {
    final sp = await SharedPreferences.getInstance();
    return PixelBackground.fromId(sp.getString(_key));
  }

  static Future<void> save(PixelBackground? bg) async {
    final sp = await SharedPreferences.getInstance();
    if (bg == null) {
      await sp.remove(_key);
    } else {
      await sp.setString(_key, bg.id);
    }
  }
}
