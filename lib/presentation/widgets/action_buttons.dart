import 'package:flutter/material.dart';

import '../../core/utils/responsive.dart';

class ActionButtons extends StatelessWidget {
  final List<Widget> children;

  /// Separacion entre botones.
  final double spacing;

  /// Ancho por debajo del cual los botones se apilan en vertical.
  final double stackBelow;

  /// En fila, reparte el ancho por igual entre todos los botones.
  final bool expand;

  /// Alineacion cuando `expand` es false.
  final MainAxisAlignment alignment;

  const ActionButtons({
    super.key,
    required this.children,
    this.spacing = 12,
    this.stackBelow = R.compactActions,
    this.expand = true,
    this.alignment = MainAxisAlignment.end,
  });

  /// Variante para acciones de dialogo: no estira, alinea a la derecha.
  const ActionButtons.dialog({
    super.key,
    required this.children,
    this.spacing = 8,
    this.stackBelow = 360,
  })  : expand = false,
        alignment = MainAxisAlignment.end;

  @override
  Widget build(BuildContext context) {
    final items = children;
    if (items.isEmpty) return const SizedBox.shrink();
    if (items.length == 1 && expand) {
      return SizedBox(width: double.infinity, child: items.first);
    }

    if (R.width(context) < stackBelow) {
      final stacked = items.reversed.toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < stacked.length; i++) ...[
            if (i > 0) SizedBox(height: spacing),
            stacked[i],
          ],
        ],
      );
    }

    return Row(
      mainAxisAlignment: alignment,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) SizedBox(width: spacing),
          if (expand) Expanded(child: items[i]) else items[i],
        ],
      ],
    );
  }
}
