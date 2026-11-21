import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/role_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../data/services/auth_service.dart';
import 'auth_widgets.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  late final _auth        = AuthService();
  final _nameCtrl    = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _loading     = false;
  bool _obscurePass = true;
  bool _obscureConf = true;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    setState(() => _error = null);

    final name     = _nameCtrl.text.trim();
    final email    = _emailCtrl.text.trim();
    final password = _passCtrl.text.trim();
    final confirm  = _confirmCtrl.text.trim();

    final invalid = Validators.firstError([
      Validators.validateName(name),
      Validators.validateEmail(email),
      Validators.validatePassword(password),
      Validators.validatePasswordConfirmation(password, confirm),
    ]);
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }

    setState(() => _loading = true);
    try {
      final conSesion = await _auth.signUp(
        email:    email,
        password: password,
        fullName: name,
      );
      if (!mounted) return;

      // Sin sesión = el proyecto exige confirmar el correo.
      if (!conSesion) {
        _showEmailConfirmationDialog();
        return;
      }

      await ref.read(roleProvider.notifier).reload();
      if (!mounted) return;
      context.go('/home');
    } on AuthFailure catch (e) {
      debugPrint('$e');
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showEmailConfirmationDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirma tu correo'),
        content: const Text(
          'Te enviamos un enlace de confirmación a tu correo electrónico. '
          'Ábrelo y luego inicia sesión.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.go('/login');
            },
            child: const Text('Ir al login'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Crear cuenta',
      subtitle: 'Únete a la comunidad AdoPet',
      onBack: () => context.canPop() ? context.pop() : context.go('/login'),
      children: [
        AuthField(
          controller: _nameCtrl,
          label: 'Nombre completo',
          hint: 'Tu nombre y apellido',
          icon: Icons.person_outline,
          textCapitalization: TextCapitalization.words,
          enabled: !_loading,
          textInputAction: TextInputAction.next,
        ),
        const AuthGap(),

        AuthField(
          controller: _emailCtrl,
          label: 'Correo electrónico',
          hint: 'ejemplo@correo.com',
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          enabled: !_loading,
          textInputAction: TextInputAction.next,
        ),
        const AuthGap(),

        AuthField(
          controller: _passCtrl,
          label: 'Contraseña',
          hint: 'Mínimo 6 caracteres',
          icon: Icons.lock_outlined,
          obscure: _obscurePass,
          enabled: !_loading,
          textInputAction: TextInputAction.next,
          onToggleObscure: () =>
              setState(() => _obscurePass = !_obscurePass),
        ),
        const AuthGap(),

        AuthField(
          controller: _confirmCtrl,
          label: 'Confirmar contraseña',
          hint: 'Repite la contraseña',
          icon: Icons.lock_outlined,
          obscure: _obscureConf,
          enabled: !_loading,
          textInputAction: TextInputAction.done,
          onToggleObscure: () =>
              setState(() => _obscureConf = !_obscureConf),
          onSubmitted: (_) => _register(),
        ),

        const AuthGap(),
        const AuthInfoBanner(
          message:
              'Todas las cuentas inician como Adoptante. Puedes solicitar el '
              'rol de Refugio desde el menú principal.',
        ),

        if (_error != null) ...[
          const AuthGap(),
          AuthErrorBanner(message: _error!),
        ],

        const AuthGap(factor: 1.6),

        AuthPrimaryButton(
          label: 'Crear cuenta',
          loading: _loading,
          onPressed: _register,
        ),

        const AuthGap(factor: 0.75),

        AuthLinkText(
          prefix: '¿Ya tienes cuenta? ',
          link: 'Inicia sesión',
          onPressed: _loading ? null : () => context.go('/login'),
        ),

        const AuthGap(factor: 0.5),
        Text(
          'Al registrarte aceptas nuestros términos y política de privacidad',
          textAlign: TextAlign.center,
          style: TextStyle(color: context.c.textSub, fontSize: 11.5),
        ),
      ],
    );
  }
}
