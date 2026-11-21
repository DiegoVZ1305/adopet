import 'package:flutter/widgets.dart';

/// Breakpoints y medidas: movil < 720 px, tablet < 1100 px, escritorio a partir de ahi.
class R {
  R._();

  static const double _wide    = 720;
  static const double _desktop = 1100;

  /// Por debajo de este ancho los pares de botones se apilan en vertical.
  static const double compactActions = 420;

  /// Ancho máximo del contenido principal (centrado en pantallas muy anchas).
  static const double maxContent = 1200.0;

  /// Ancho máximo para formularios (login, solicitudes, etc.).
  static const double maxForm = 520.0;

  // Detección
  static double width(BuildContext ctx)   => MediaQuery.sizeOf(ctx).width;
  static double height(BuildContext ctx)  => MediaQuery.sizeOf(ctx).height;
  static bool isWide(BuildContext ctx)    => width(ctx) >= _wide;
  static bool isDesktop(BuildContext ctx) => width(ctx) >= _desktop;
  static bool isTablet(BuildContext ctx) {
    final w = width(ctx);
    return w >= _wide && w < _desktop;
  }

  /// Teléfonos pequeños (iPhone SE y similares): hay que apretar paddings.
  static bool isCompact(BuildContext ctx) => width(ctx) < 380;

  /// Pantalla baja (móvil en horizontal, teclado abierto): menos aire vertical.
  static bool isShort(BuildContext ctx) => height(ctx) < 600;

  // Espaciado proporcional al dispositivo
  /// Margen lateral del contenido.
  static double sidePad(BuildContext ctx) {
    final w = width(ctx);
    if (w >= _desktop) return 32;
    if (w >= _wide)    return 24;
    if (w < 380)       return 16;
    return 20;
  }

  /// Separación vertical base entre bloques.
  static double gap(BuildContext ctx) => isWide(ctx) ? 20 : 16;

  /// Padding listo para usar en un ScrollView de página.
  static EdgeInsets pagePad(BuildContext ctx, {double top = 0, double bottom = 24}) =>
      EdgeInsets.fromLTRB(sidePad(ctx), top, sidePad(ctx), bottom);

  /// Escala tipográfica suave: el texto grande crece en pantallas anchas.
  static double scale(BuildContext ctx, double base) {
    if (isDesktop(ctx)) return base * 1.15;
    if (isWide(ctx))    return base * 1.08;
    if (isCompact(ctx)) return base * 0.92;
    return base;
  }

  // Columnas del grid de mascotas
  static int petCols(BuildContext ctx) {
    final w = width(ctx);
    if (w >= 1400) return 5;
    if (w >= 1100) return 4;
    if (w >= 580)  return 3;
    return 2;
  }

  // Columnas del grid de refugios
  static int shelterCols(BuildContext ctx) {
    final w = width(ctx);
    if (w >= 1100) return 3;
    if (w >= 720)  return 2;
    return 1;
  }

  // Wrapper que centra y limita el ancho
  static Widget constrain(Widget child, {double maxWidth = maxContent}) =>
      Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}
