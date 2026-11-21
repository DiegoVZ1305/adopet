import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';

/// Temas claro y oscuro de la app.
///
/// Las constantes de color de abajo son las del tema claro y siguen aqui
/// para las pantallas que todavia no leen la paleta del contexto. Las que
/// ya migraron usan `context.c` (ver [AppColors]).
class AppTheme {
  // 20 % naranja
  static const Color primary     = Color(0xFFE8690B); // relleno de botones
  static const Color primaryDeep = Color(0xFFB85400); // naranja con contraste AA
  static const Color primarySoft = Color(0xFFFFF1E6); // fondo naranja al 8 %

  // 30 % negro
  static const Color ink      = Color(0xFF121212); // negro base
  static const Color textMain = ink;
  static const Color textSub  = Color(0xFF6B6B6B); // gris de apoyo

  // 50 % blanco
  static const Color bg      = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFF6F6F7); // casi blanco
  static const Color border  = Color(0xFFE4E4E6);

  // Colores semanticos (estado, no marca)
  static const Color success = Color(0xFF1E7D4F);
  static const Color danger  = Color(0xFFC62828);
  static const Color warning = Color(0xFFB26A00);

  // Medidas compartidas
  /// Alto minimo de un boton: objetivo tactil comodo en movil.
  static const double buttonHeight = 48;
  static const double radius       = 12;
  static const double radiusSmall  = 10;

  static final BorderRadius _br      = BorderRadius.circular(radius);
  static final BorderRadius _brSmall = BorderRadius.circular(radiusSmall);

  static OutlineInputBorder _input(Color c, [double w = 1]) =>
      OutlineInputBorder(
        borderRadius: _brSmall,
        borderSide: BorderSide(color: c, width: w),
      );

  static final ThemeData light = _build(AppColors.light, Brightness.light);
  static final ThemeData dark  = _build(AppColors.dark,  Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) => ThemeData(
    useMaterial3: true,
    brightness: brightness,
    extensions: [c],

    colorScheme: ColorScheme.fromSeed(
      seedColor: c.primary,
      brightness: brightness,
    ).copyWith(
      primary:            c.primary,
      onPrimary:          c.onAccent,
      primaryContainer:   c.primarySoft,
      onPrimaryContainer: c.primaryDeep,
      secondary:          c.ink,
      onSecondary:        c.onAccent,
      surface:            c.bg,
      onSurface:          c.textMain,
      surfaceContainerHighest: c.surface,
      outline:            c.border,
      error:              c.danger,
    ),

    scaffoldBackgroundColor: c.bg,
    splashFactory: InkSparkle.splashFactory,

    // AppBar
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: c.textMain,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: c.textMain,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      iconTheme: IconThemeData(color: c.textMain, size: 22),
      actionsIconTheme: IconThemeData(color: c.textMain, size: 22),
      systemOverlayStyle: brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    ),

    // Sin ancho infinito: cada boton ocupa lo que le de su contenedor.
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: c.onAccent,
        disabledBackgroundColor: c.border,
        disabledForegroundColor: c.textSub,
        minimumSize: const Size(72, buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: _br),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
        ),
      ),
    ),

    // Botón secundario — negro relleno
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.ink,
        foregroundColor: c.onAccent,
        disabledBackgroundColor: c.border,
        disabledForegroundColor: c.textSub,
        minimumSize: const Size(72, buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: _br),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),

    // Botón outlined — borde fino
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.textMain,
        disabledForegroundColor: c.textSub,
        minimumSize: const Size(72, buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        side: BorderSide(color: c.border, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: _br),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),

    // TextButton
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.primaryDeep,
        minimumSize: const Size(48, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: _brSmall),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),

    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: c.textMain,
        minimumSize: const Size(44, 44),
      ),
    ),

    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.primary,
      foregroundColor: c.onAccent,
      elevation: 2,
      focusElevation: 2,
      hoverElevation: 3,
      highlightElevation: 2,
    ),

    // Inputs — borde fino, sin fondo gris
    // Campos rellenos: sin fondo apenas se distinguian del panel, sobre
    // todo en oscuro, donde el borde solo no basta.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      border:            _input(c.border),
      enabledBorder:     _input(c.border),
      focusedBorder:     _input(c.primary, 1.6),
      errorBorder:       _input(c.danger),
      focusedErrorBorder:_input(c.danger, 1.6),
      disabledBorder:    _input(c.border),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle:  TextStyle(color: c.textSub, fontSize: 14),
      labelStyle: TextStyle(color: c.textSub, fontSize: 14),
      floatingLabelStyle: TextStyle(color: c.primaryDeep, fontSize: 14),
      prefixIconColor: c.textSub,
      suffixIconColor: c.textSub,
      errorStyle: TextStyle(color: c.danger, fontSize: 12),
    ),

    // Divisores
    dividerTheme: DividerThemeData(
      color: c.border,
      space: 1,
      thickness: 1,
    ),

    // Cards — sin sombra, borde sutil
    cardTheme: CardThemeData(
      elevation: 0,
      color: c.bg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: _br,
        side: BorderSide(color: c.border),
      ),
      margin: EdgeInsets.zero,
    ),

    // Diálogos
    dialogTheme: DialogThemeData(
      backgroundColor: c.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: TextStyle(
        color: c.textMain,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
      contentTextStyle: TextStyle(
        color: c.textSub,
        fontSize: 14,
        height: 1.4,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
    ),

    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      showDragHandle: true,
      dragHandleColor: c.border,
    ),

    // Snackbar
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.ink,
      contentTextStyle: TextStyle(color: c.bg, fontSize: 14),
      actionTextColor: c.primary,
      shape: RoundedRectangleBorder(borderRadius: _brSmall),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
    ),

    // ListTile
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      minLeadingWidth: 24,
      iconColor: c.textSub,
      titleTextStyle: TextStyle(
        color: c.textMain,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      subtitleTextStyle: TextStyle(color: c.textSub, fontSize: 13),
    ),

    // TabBar
    tabBarTheme: TabBarThemeData(
      labelColor: c.primaryDeep,
      unselectedLabelColor: c.textSub,
      indicatorColor: c.primary,
      dividerColor: c.border,
      labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      unselectedLabelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    ),

    // Chip
    chipTheme: ChipThemeData(
      backgroundColor: c.bg,
      selectedColor: c.primarySoft,
      checkmarkColor: c.primaryDeep,
      labelStyle: TextStyle(
        color: c.textMain,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      secondaryLabelStyle: TextStyle(
        color: c.primaryDeep,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(color: c.border),
      shape: RoundedRectangleBorder(borderRadius: _brSmall),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),

    // Navegación
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.bg,
      surfaceTintColor: Colors.transparent,
      indicatorColor: c.primarySoft,
      elevation: 0,
      height: 64,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 11.5,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? primaryDeep : c.textSub,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: 23,
          color: s.contains(WidgetState.selected) ? primaryDeep : c.textSub,
        ),
      ),
    ),

    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: c.bg,
      indicatorColor: c.primarySoft,
      selectedIconTheme: IconThemeData(color: c.primaryDeep, size: 24),
      unselectedIconTheme: IconThemeData(color: c.textSub, size: 22),
      selectedLabelTextStyle: TextStyle(
        color: c.primaryDeep,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      unselectedLabelTextStyle: TextStyle(color: c.textSub, fontSize: 12),
    ),

    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? bg : c.bg,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? primary : c.border,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? primary : c.border,
      ),
    ),

    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.primary,
      linearTrackColor: c.border,
      circularTrackColor: Colors.transparent,
    ),

    sliderTheme: SliderThemeData(
      activeTrackColor: c.primary,
      inactiveTrackColor: c.border,
      thumbColor: c.primary,
      overlayColor: c.primarySoft,
    ),

    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? primary : Colors.transparent,
      ),
      checkColor: WidgetStatePropertyAll(c.onAccent),
      side: BorderSide(color: c.border, width: 1.6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),

    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? primary : c.textSub,
      ),
    ),
  );
}
