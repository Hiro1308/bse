import 'package:material_ui/material_ui.dart';

import '../../../core/theme/pixel_typography.dart';
import 'pixel_card.dart';
import 'pixel_cycle_control.dart';
import 'pixel_style.dart';

/// Selector de dos niveles: tipo (ej. "afro") y variante (ej. "dark").
///
/// El botón de quitar (si [showClear]) va en la fila del tipo.
class PixelDeepPickerControl extends StatelessWidget {
  const PixelDeepPickerControl({
    super.key,
    required this.title,
    required this.typeLabel,
    required this.typeValue,
    required this.typeCountText,
    required this.onTypePrev,
    required this.onTypeNext,
    required this.itemLabel,
    required this.itemValue,
    required this.itemCountText,
    required this.onItemPrev,
    required this.onItemNext,
    this.showClear = false,
    this.onClear,
    this.style = PixelStyle.parchment,
  });

  final String title;

  final String typeLabel;
  final String typeValue;
  final String typeCountText;
  final VoidCallback? onTypePrev;
  final VoidCallback? onTypeNext;

  final String itemLabel;
  final String itemValue;
  final String itemCountText;
  final VoidCallback? onItemPrev;
  final VoidCallback? onItemNext;

  final bool showClear;
  final VoidCallback? onClear;
  final PixelStyle style;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title.toUpperCase(),
          style: PixelFonts.title(size: 11, color: style.text),
        ),
        const SizedBox(height: 8),
        PixelDivider(dark: style.borderDark, light: style.borderLight),
        const SizedBox(height: 10),
        PixelCycleControl(
          label: typeLabel,
          value: typeValue,
          countText: typeCountText,
          onPrev: onTypePrev,
          onNext: onTypeNext,
          showClear: showClear,
          onClear: onClear,
          style: style,
        ),
        const SizedBox(height: 10),
        PixelCycleControl(
          label: itemLabel,
          value: itemValue,
          countText: itemCountText,
          onPrev: onItemPrev,
          onNext: onItemNext,
          style: style,
        ),
      ],
    );
  }
}
