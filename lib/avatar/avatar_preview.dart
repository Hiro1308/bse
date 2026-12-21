import 'package:bse/avatar/sprite_cell.dart';
import 'package:material_ui/material_ui.dart';
import 'avatar_model.dart';

class AvatarPreview extends StatelessWidget {
  final AvatarConfig cfg;
  final double size;

  const AvatarPreview({super.key, required this.cfg, required this.size});

  @override
  Widget build(BuildContext context) {
    const col = 0;
    final row = cfg.facingRow.clamp(0, 3);

    Widget layer(String? p) {
      if (p == null || p.isEmpty) return const SizedBox.shrink();
      return SpriteCell(
        assetPath: p,
        col: col,
        row: row,
        size: size, // ✅ antes estaba hardcodeado a 200
        cellWidthPx: 64,
        cellHeightPx: 64,
        insetPx: 1,
      );
    }

    // Orden recomendado (de atrás hacia adelante):
    // 1) base body
    // 2) legs/feet
    // 3) torso/waist/clothes
    // 4) arms/shoulders (arriba del body)
    // 5) head + face
    // 6) hair + beards/facial
    // 7) hat/helmet
    // 8) accessory (gafas/mask/etc)
    //
    // Addons: depende del pack. Si son "cola/alas" normalmente van atrás del torso
    // pero por ahora los dejo relativamente abajo (después del bodyBase).
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Base
          layer(cfg.bodyBase),

          // Lower body
          layer(cfg.legs),
          layer(cfg.feet),

          // Torso/waist/clothes (si ya los tenés en cfg)
          //layer(cfg.torso),
          layer(cfg.waist),
          layer(cfg.clothes),

          // Arms & shoulders (✅ arriba del cuerpo)
          layer(cfg.arms),
          layer(cfg.shoulders),

          // Head + face
          layer(cfg.head),
          layer(cfg.eyes),

          // Hair / facial hair
          layer(cfg.hair),
          layer(cfg.beards),
          layer(cfg.facial),

          // Headwear
          layer(cfg.hat),
          layer(cfg.helmet),
        ],
      ),
    );
  }
}
