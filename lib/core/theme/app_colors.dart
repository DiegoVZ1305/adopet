import 'package:flutter/material.dart';

/// Colores de la app que cambian con el modo claro u oscuro.
///
/// Van como `ThemeExtension` y no como constantes porque una constante no
/// puede depender del tema. Se leen con `context.c`:
///
/// ```dart
/// Container(color: context.c.surface)
/// ```
@immutable
class AppColors extends ThemeExtension<AppColors> {
  /// Naranja de relleno: botones y acentos grandes.
  final Color primary;

  /// Naranja para texto e iconos pequeños, con contraste suficiente.
  final Color primaryDeep;

  /// Fondo naranja muy tenue.
  final Color primarySoft;

  /// Color de mayor contraste frente al fondo: texto y botones secundarios.
  final Color ink;

  /// Fondo de la pantalla.
  final Color bg;

  /// Fondo de bloques rellenos: campos, chips, marcadores.
  final Color surface;

  /// Fondo de una tarjeta o barra que se levanta sobre [bg].
  ///
  /// En claro es blanco igual que el fondo y se separa con borde y sombra.
  /// En oscuro una sombra negra no se ve, asi que la tarjeta tiene que ser
  /// mas clara que el fondo o desaparece.
  final Color card;

  /// Color de la sombra de las tarjetas.
  final Color shadow;

  /// Lineas y bordes.
  final Color border;

  final Color textMain;
  final Color textSub;

  /// Texto que va encima de `primary` o de `ink`.
  final Color onAccent;

  /// Panel de marca del login en escritorio.
  ///
  /// NO cambia con el tema a proposito. Antes usaba `ink`, que en oscuro
  /// se invierte a casi blanco: el panel se volvia claro y el texto
  /// blanco de encima desaparecia.
  final Color brand;

  /// Texto encima de [brand].
  final Color onBrand;

  final Color success;
  final Color danger;
  final Color warning;

  const AppColors({
    required this.primary,
    required this.primaryDeep,
    required this.primarySoft,
    required this.ink,
    required this.bg,
    required this.surface,
    required this.card,
    required this.shadow,
    required this.border,
    required this.textMain,
    required this.textSub,
    required this.onAccent,
    required this.brand,
    required this.onBrand,
    required this.success,
    required this.danger,
    required this.warning,
  });

  /// 50 % blanco, 30 % negro, 20 % naranja.
  static const AppColors light = AppColors(
    primary:     Color(0xFFE8690B),
    primaryDeep: Color(0xFFAD4F00),
    primarySoft: Color(0xFFFFF1E6),
    ink:         Color(0xFF121212),
    bg:          Color(0xFFFFFFFF),
    surface:     Color(0xFFF6F6F7),
    card:        Color(0xFFFFFFFF),
    shadow:      Color(0x1A000000),
    border:      Color(0xFFCBCBD4),
    textMain:    Color(0xFF121212),
    textSub:     Color(0xFF6B6B6B),
    onAccent:    Color(0xFFFFFFFF),
    brand:       Color(0xFF16161A),
    onBrand:     Color(0xFFFFFFFF),
    success:     Color(0xFF1E7D4F),
    danger:      Color(0xFFC62828),
    warning:     Color(0xFF9E5E00),
  );

  /// El mismo reparto invertido: el negro pasa a ser el fondo y el blanco
  /// el texto. El naranja se aclara porque sobre fondo oscuro el tono
  /// profundo no tiene contraste.
  static const AppColors dark = AppColors(
    primary:     Color(0xFFFF8A3D),
    primaryDeep: Color(0xFFFFA76B),
    primarySoft: Color(0xFF2A1A0E),
    ink:         Color(0xFFF2F2F2),
    bg:          Color(0xFF121212),
    surface:     Color(0xFF26262B),
    card:        Color(0xFF1E1E22),
    shadow:      Color(0x66000000),
    border:      Color(0xFF454550),
    textMain:    Color(0xFFF2F2F2),
    textSub:     Color(0xFFA2A2AA),
    onAccent:    Color(0xFF121212),
    brand:       Color(0xFF16161A),
    onBrand:     Color(0xFFFFFFFF),
    success:     Color(0xFF5FD39B),
    danger:      Color(0xFFFF6B6B),
    warning:     Color(0xFFFFC168),
  );

  @override
  AppColors copyWith({
    Color? primary,
    Color? primaryDeep,
    Color? primarySoft,
    Color? ink,
    Color? bg,
    Color? surface,
    Color? shadow,
    Color? card,
    Color? border,
    Color? textMain,
    Color? textSub,
    Color? onAccent,
    Color? brand,
    Color? onBrand,
    Color? success,
    Color? danger,
    Color? warning,
  }) =>
      AppColors(
        primary:     primary     ?? this.primary,
        primaryDeep: primaryDeep ?? this.primaryDeep,
        primarySoft: primarySoft ?? this.primarySoft,
        ink:         ink         ?? this.ink,
        bg:          bg          ?? this.bg,
        surface:     surface     ?? this.surface,
        shadow:      shadow      ?? this.shadow,
        card:        card        ?? this.card,
        border:      border      ?? this.border,
        textMain:    textMain    ?? this.textMain,
        textSub:     textSub     ?? this.textSub,
        onAccent:    onAccent    ?? this.onAccent,
        brand:       brand       ?? this.brand,
        onBrand:     onBrand     ?? this.onBrand,
        success:     success     ?? this.success,
        danger:      danger      ?? this.danger,
        warning:     warning     ?? this.warning,
      );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color m(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      primary:     m(primary,     other.primary),
      primaryDeep: m(primaryDeep, other.primaryDeep),
      primarySoft: m(primarySoft, other.primarySoft),
      ink:         m(ink,         other.ink),
      bg:          m(bg,          other.bg),
      surface:     m(surface,     other.surface),
      shadow:      m(shadow, other.shadow),
      card:        m(card, other.card),
      border:      m(border,      other.border),
      textMain:    m(textMain,    other.textMain),
      textSub:     m(textSub,     other.textSub),
      onAccent:    m(onAccent,    other.onAccent),
      brand:       m(brand,       other.brand),
      onBrand:     m(onBrand,     other.onBrand),
      success:     m(success,     other.success),
      danger:      m(danger,      other.danger),
      warning:     m(warning,     other.warning),
    );
  }
}

/// Atajo para leer la paleta: `context.c.surface`.
extension AppColorsX on BuildContext {
  AppColors get c =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
