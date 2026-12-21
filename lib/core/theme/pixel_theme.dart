import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/pixel/pixel_border.dart';
import 'pixel_colors.dart';
import 'pixel_typography.dart';

export 'pixel_colors.dart';
export 'pixel_typography.dart';

/// Tema global estilo RPG: madera, pergamino y oro.
///
/// Los widgets Material que quedan en la app (campos de texto,
/// dropdowns, chips, checkboxes, diálogos, date picker…) toman de acá
/// los bordes pixelados y las fuentes, así se ven consistentes con
/// los componentes de `shared/widgets/pixel`.
ThemeData buildPixelTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: PixelColors.gold,
    onPrimary: PixelColors.ink,
    primaryContainer: PixelColors.goldLight,
    onPrimaryContainer: PixelColors.ink,
    secondary: PixelColors.woodLight,
    onSecondary: PixelColors.cream,
    tertiary: PixelColors.herb,
    onTertiary: PixelColors.cream,
    error: PixelColors.hp,
    onError: PixelColors.cream,
    surface: PixelColors.parchment,
    onSurface: PixelColors.ink,
    onSurfaceVariant: PixelColors.inkMuted,
    surfaceContainerLowest: PixelColors.parchmentLight,
    surfaceContainerLow: PixelColors.parchmentLight,
    surfaceContainer: PixelColors.parchment,
    surfaceContainerHigh: PixelColors.parchmentDark,
    surfaceContainerHighest: PixelColors.parchmentDark,
    outline: PixelColors.woodDarkest,
    outlineVariant: PixelColors.parchmentShade,
    shadow: Colors.black,
    inverseSurface: PixelColors.woodDark,
    onInverseSurface: PixelColors.cream,
    inversePrimary: PixelColors.goldLight,
    surfaceTint: Colors.transparent,
  );

  const outline = BorderSide(color: PixelColors.woodDarkest, width: 3);
  const panelShape = PixelBorder(side: outline, step: 3);
  final textTheme = PixelFonts.textTheme(PixelColors.ink);
  const buttonPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 14);

  ButtonStyle buttonStyle({
    required Color bg,
    required Color fg,
  }) =>
      ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? PixelColors.parchmentShade : bg,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? PixelColors.inkMuted : fg,
        ),
        overlayColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.pressed)
              ? Colors.black.withValues(alpha: .15)
              : s.contains(WidgetState.hovered)
                  ? Colors.white.withValues(alpha: .12)
                  : null,
        ),
        textStyle: WidgetStatePropertyAll(PixelFonts.button()),
        padding: const WidgetStatePropertyAll(buttonPadding),
        shape: const WidgetStatePropertyAll(panelShape),
        side: const WidgetStatePropertyAll(outline),
        elevation: const WidgetStatePropertyAll(0),
        splashFactory: NoSplash.splashFactory,
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: PixelColors.woodDark,
    canvasColor: PixelColors.parchment,
    textTheme: textTheme,
    primaryTextTheme: PixelFonts.textTheme(PixelColors.cream),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.white.withValues(alpha: .08),
    iconTheme: const IconThemeData(color: PixelColors.ink, size: 20),
    dividerTheme: const DividerThemeData(
      color: PixelColors.parchmentShade,
      thickness: 2,
      space: 2,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: PixelColors.woodDark,
      foregroundColor: PixelColors.cream,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: PixelFonts.title(
          size: 13, color: PixelColors.cream, shadow: true),
      shape: const Border(
        bottom: BorderSide(color: PixelColors.gold, width: 2),
      ),
    ),
    cardTheme: const CardThemeData(
      color: PixelColors.parchment,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: panelShape,
      margin: EdgeInsets.symmetric(vertical: 4),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: buttonStyle(bg: PixelColors.gold, fg: PixelColors.ink),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: buttonStyle(bg: PixelColors.woodLight, fg: PixelColors.cream),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: buttonStyle(bg: PixelColors.parchment, fg: PixelColors.ink),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        foregroundColor: const WidgetStatePropertyAll(PixelColors.woodLight),
        textStyle: WidgetStatePropertyAll(
          PixelFonts.button(size: 9).copyWith(
            decoration: TextDecoration.underline,
          ),
        ),
        shape: const WidgetStatePropertyAll(PixelBorder(step: 2)),
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStatePropertyAll(
            PixelColors.gold.withValues(alpha: .25)),
      ),
    ),
    iconButtonTheme: const IconButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll(PixelBorder(step: 2)),
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: PixelColors.gold,
      foregroundColor: PixelColors.ink,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: PixelBorder(side: outline, step: 4),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: PixelColors.parchmentLight,
      isDense: false,
      contentPadding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      border: const PixelInputBorder(
        borderSide: BorderSide(color: PixelColors.woodDark, width: 3),
      ),
      enabledBorder: const PixelInputBorder(
        borderSide: BorderSide(color: PixelColors.woodDark, width: 3),
      ),
      focusedBorder: const PixelInputBorder(
        borderSide: BorderSide(color: PixelColors.goldDark, width: 3),
      ),
      errorBorder: const PixelInputBorder(
        borderSide: BorderSide(color: PixelColors.hp, width: 3),
      ),
      focusedErrorBorder: const PixelInputBorder(
        borderSide: BorderSide(color: PixelColors.hpDark, width: 3),
      ),
      disabledBorder: const PixelInputBorder(
        borderSide: BorderSide(color: PixelColors.parchmentShade, width: 3),
      ),
      labelStyle: PixelFonts.body(size: 21, color: PixelColors.inkMuted),
      floatingLabelStyle:
          PixelFonts.body(size: 19, color: PixelColors.woodLight),
      hintStyle: PixelFonts.body(size: 21, color: PixelColors.parchmentShade),
      helperStyle: PixelFonts.body(size: 18, color: PixelColors.inkMuted),
      errorStyle: PixelFonts.body(size: 18, color: PixelColors.hp),
      prefixIconColor: PixelColors.inkMuted,
      suffixIconColor: PixelColors.inkMuted,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: PixelColors.ink,
      selectionColor: PixelColors.gold.withValues(alpha: .5),
      selectionHandleColor: PixelColors.goldDark,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: PixelColors.parchment,
      selectedColor: PixelColors.gold,
      disabledColor: PixelColors.parchmentShade,
      checkmarkColor: PixelColors.ink,
      side: const BorderSide(color: PixelColors.woodDarkest, width: 2),
      shape: const PixelBorder(
        side: BorderSide(color: PixelColors.woodDarkest, width: 2),
        step: 2,
      ),
      labelStyle: PixelFonts.body(size: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      elevation: 0,
      pressElevation: 0,
    ),
    checkboxTheme: CheckboxThemeData(
      shape: const RoundedRectangleBorder(),
      side: const BorderSide(color: PixelColors.woodDarkest, width: 2),
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? PixelColors.gold
            : PixelColors.parchmentLight,
      ),
      checkColor: const WidgetStatePropertyAll(PixelColors.ink),
      splashRadius: 0,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? PixelColors.goldLight
            : PixelColors.parchmentLight,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? PixelColors.goldDark
            : PixelColors.parchmentShade,
      ),
      trackOutlineColor:
          const WidgetStatePropertyAll(PixelColors.woodDarkest),
    ),
    listTileTheme: ListTileThemeData(
      textColor: PixelColors.ink,
      iconColor: PixelColors.ink,
      titleTextStyle: PixelFonts.body(size: 22),
      subtitleTextStyle: PixelFonts.body(size: 18, color: PixelColors.inkMuted),
    ),
    expansionTileTheme: const ExpansionTileThemeData(
      textColor: PixelColors.ink,
      collapsedTextColor: PixelColors.ink,
      iconColor: PixelColors.ink,
      collapsedIconColor: PixelColors.inkMuted,
      shape: Border(),
      collapsedShape: Border(),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: PixelColors.parchment,
      modalBackgroundColor: PixelColors.parchment,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalElevation: 0,
      dragHandleColor: PixelColors.woodLight,
      shape: PixelBorder(side: outline, step: 4),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: PixelColors.parchment,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: panelShape,
      titleTextStyle: PixelFonts.title(size: 12),
      contentTextStyle: PixelFonts.body(size: 21),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: PixelColors.woodDark,
      contentTextStyle: PixelFonts.body(size: 20, color: PixelColors.cream),
      actionTextColor: PixelColors.goldLight,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: const PixelBorder(
        side: BorderSide(color: PixelColors.gold, width: 2),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: PixelColors.parchment,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: panelShape,
      textStyle: PixelFonts.body(size: 21),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: const ShapeDecoration(
        color: PixelColors.woodDarkest,
        shape: PixelBorder(
          side: BorderSide(color: PixelColors.gold, width: 1),
          step: 2,
        ),
      ),
      textStyle: PixelFonts.body(size: 18, color: PixelColors.cream),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: PixelColors.gold,
      linearTrackColor: PixelColors.woodDark,
      circularTrackColor: Colors.transparent,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(
          PixelColors.gold.withValues(alpha: .7)),
      radius: Radius.zero,
      thickness: const WidgetStatePropertyAll(6),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: PixelColors.parchment,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: panelShape,
      headerBackgroundColor: PixelColors.woodDark,
      headerForegroundColor: PixelColors.cream,
      headerHeadlineStyle: PixelFonts.title(size: 14, color: PixelColors.cream),
      headerHelpStyle: PixelFonts.body(size: 18, color: PixelColors.cream),
      dayStyle: PixelFonts.body(size: 20),
      yearStyle: PixelFonts.body(size: 20),
      weekdayStyle: PixelFonts.body(size: 18, color: PixelColors.inkMuted),
      dayShape: const WidgetStatePropertyAll(PixelBorder(step: 2)),
      todayBorder: const BorderSide(color: PixelColors.goldDark, width: 2),
      cancelButtonStyle: ButtonStyle(
        foregroundColor: const WidgetStatePropertyAll(PixelColors.woodLight),
        textStyle: WidgetStatePropertyAll(PixelFonts.button(size: 9)),
      ),
      confirmButtonStyle: ButtonStyle(
        foregroundColor: const WidgetStatePropertyAll(PixelColors.ink),
        textStyle: WidgetStatePropertyAll(PixelFonts.button(size: 9)),
      ),
    ),
  );
}
