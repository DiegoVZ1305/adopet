import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/role_provider.dart';
import '../../../core/utils/validators.dart';
import '../../../data/services/auth_service.dart';
import 'auth_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late final _auth      = AuthService();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();

  bool _loading     = false;
  bool _obscurePass = true;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() => _error = null);

    final email    = _emailCtrl.text.trim();
    final password = _passCtrl.text.trim();

    final invalid = Validators.firstError([
      Validators.validateEmail(email),
      Validators.validatePassword(password),
    ]);
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }

    setState(() => _loading = true);
    try {
      await _auth.signIn(email: email, password: password);
      if (!mounted) return;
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

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Bienvenido de nuevo',
      subtitle: 'Inicia sesión para continuar en AdoPet',
      children: [
        // AutofillGroup deja que el gestor de contraseñas rellene los dos
        // campos de una vez y ofrezca guardarlos al entrar.
        AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthField(
                controller: _emailCtrl,
                label: 'Correo electrónico',
                hint: 'ejemplo@correo.com',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                enabled: !_loading,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
              ),
              const AuthGap(),
              AuthField(
                controller: _passCtrl,
                label: 'Contraseña',
                hint: 'Tu contraseña',
                icon: Icons.lock_outlined,
                obscure: _obscurePass,
                enabled: !_loading,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onToggleObscure: () =>
                    setState(() => _obscurePass = !_obscurePass),
                onSubmitted: (_) => _login(),
              ),
            ],
          ),
        ),

        if (_error != null) ...[
          const AuthGap(),
          AuthErrorBanner(message: _error!),
        ],

        const AuthGap(factor: 1.6),

        AuthPrimaryButton(
          label: 'Iniciar sesión',
          loading: _loading,
          onPressed: _login,
        ),

        const AuthGap(factor: 1.4),
        const AuthDivider(),
        const AuthGap(factor: 0.4),

        AuthLinkText(
          prefix: '¿No tienes cuenta? ',
          link: 'Regístrate',
          onPressed: _loading ? null : () => context.push('/register'),
        ),
      ],
    );
  }
}
