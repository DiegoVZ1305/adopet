import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Pantalla sin contenido: icono grande, titulo y explicacion.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    // Con scroll: en una pantalla baja (movil apaisado, teclado abierto o
    // dentro de media pestaña) el bloque no cabia y desbordaba.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: context.c.border),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: TextStyle(color: context.c.textSub, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 24),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Fallo de carga con boton de reintentar.
class ErrorState extends StatelessWidget {
  final String title;
  final String? message;
  final VoidCallback? onRetry;
  final IconData icon;

  const ErrorState({
    super.key,
    this.title = 'Algo salió mal',
    this.message,
    this.onRetry,
    this.icon = Icons.error_outline,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: icon,
      title: title,
      subtitle: message,
      action: onRetry == null
          ? null
          : ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Reintentar'),
            ),
    );
  }
}

/// Dato resumido: icono, numero grande y etiqueta.
class StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const StatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 28),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                label,
                style: TextStyle(color: context.c.textSub, fontSize: 12),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Opcion de un grupo tipo segmento (especie, genero, filtro).
class SelectButton extends StatelessWidget {
  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback? onTap;

  const SelectButton({
    super.key,
    required this.label,
    required this.selected,
    required this.selectedColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? selectedColor : context.c.surface,
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: selected ? context.c.onAccent : context.c.textMain,
              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

/// Recuadro gris con un icono, para la imagen que falta o no carga.
class ImagePlaceholder extends StatelessWidget {
  final IconData icon;
  final double iconSize;

  /// Lado de la caja. Sin valor, ocupa el espacio que le den.
  final double? size;
  /// Sin valor, salen de la paleta del tema.
  final Color? color;
  final Color? background;

  const ImagePlaceholder({
    super.key,
    this.icon = Icons.pets,
    this.iconSize = 32,
    this.size,
    this.color,
    this.background,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        color: background ?? context.c.surface,
        child: Center(
          child: Icon(icon, size: iconSize, color: color ?? context.c.textSub),
        ),
      );
}

/// Imagen remota con marcador propio mientras carga y si falla.
///
/// Decodifica al tamano en que se va a pintar en lugar de a resolucion
/// completa: una foto de 2000 px en una celda de 150 px gastaba memoria y
/// tiempo de decodificado en cada tarjeta de la cuadricula.
class RemoteImage extends StatelessWidget {
  final String? url;

  /// Ancho en el que se pinta. Guia el tamano de decodificado.
  final double? width;
  final double? height;
  final BoxFit fit;

  /// Icono del marcador cuando no hay imagen o falla la carga.
  final IconData placeholderIcon;
  final double placeholderIconSize;

  const RemoteImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholderIcon = Icons.pets,
    this.placeholderIconSize = 32,
  });

  @override
  Widget build(BuildContext context) {
    final placeholder = ImagePlaceholder(
      icon: placeholderIcon,
      iconSize: placeholderIconSize,
      size: width != null && width == height ? width : null,
    );

    if (url == null || url!.isEmpty) return placeholder;

    final dpr = MediaQuery.devicePixelRatioOf(context);

    if (width != null) return _image(width! * dpr, placeholder);

    // Sin ancho fijo (celda de cuadricula) lo mide el propio hueco.
    return LayoutBuilder(
      builder: (_, constraints) => _image(
        constraints.hasBoundedWidth ? constraints.maxWidth * dpr : 1000,
        placeholder,
      ),
    );
  }

  Widget _image(double decodeWidth, Widget placeholder) => Image.network(
        url!,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: decodeWidth.round().clamp(64, 2000),
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => placeholder,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : placeholder,
      );
}

/// Par etiqueta-valor de las fichas de datos.
class LabeledValue {
  final String label;
  final String value;
  const LabeledValue(this.label, this.value);
}
