import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/role_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../data/services/auth_service.dart';

/// Cierra la sesion tras confirmar, y lleva al login.
///
/// Vive aqui y no en cada pantalla porque estaba duplicado y las dos
/// copias no hacian lo mismo: la de inicio salia de un toque, sin
/// preguntar, y la del perfil si confirmaba.
///
/// Limpia el perfil en memoria antes de salir: si no, la siguiente cuenta
/// que entre ve por un instante el rol de la anterior.
Future<void> cerrarSesion(BuildContext context, WidgetRef ref) async {
  final confirmado = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Cerrar sesión'),
      content: const Text('¿Seguro que quieres salir de tu cuenta?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: ctx.c.danger,
            foregroundColor: ctx.c.onAccent,
          ),
          child: const Text('Salir'),
        ),
      ],
    ),
  );
  if (confirmado != true) return;

  ref.read(roleProvider.notifier).clear();
  try {
    await AuthService().signOut();
  } catch (e) {
    // Si falla la llamada al servidor la sesion local ya se limpio, asi
    // que se sale igual en lugar de dejar al usuario atrapado.
    debugPrint('Error al cerrar sesion: $e');
  }
  if (context.mounted) context.go('/login');
}

/// Boton de cerrar sesion para la barra superior.
class LogoutButton extends ConsumerWidget {
  const LogoutButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      icon: const Icon(Icons.logout_outlined),
      tooltip: 'Cerrar sesión',
      onPressed: () => cerrarSesion(context, ref),
    );
  }
}
