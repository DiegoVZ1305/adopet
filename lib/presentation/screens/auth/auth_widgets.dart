import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/responsive.dart';

/// Layout de login y registro: columna en movil, tarjeta en tablet, dos paneles en escritorio.
class AuthShell extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;

  /// Se muestra arriba a la izquierda en telefono/tablet (volver atras).
  final VoidCallback? onBack;

  const AuthShell({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final desktop = R.isDesktop(context);

    final form = _AuthForm(
      title: title,
      subtitle: subtitle,
      showLogo: !desktop,
      children: children,
    );

    if (desktop) {
      return Scaffold(
        backgroundColor: context.c.bg,
        body: Row(
          children: [
            const Expanded(flex: 5, child: _BrandPanel()),
            VerticalDivider(width: 1, thickness: 1, color: context.c.border),
            Expanded(
              flex: 6,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 48, vertical: 40),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: R.maxForm),
                    child: form,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final tablet = R.isTablet(context);

    // El boton de volver va en el AppBar: en una Column desbordaba con la ventana a 1 px.
    return Scaffold(
      backgroundColor: tablet ? context.c.surface : context.c.bg,
      appBar: onBack == null
          ? null
          : AppBar(
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Volver',
                onPressed: onBack,
              ),
            ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: R.sidePad(context),
              vertical: R.isShort(context) ? 16 : 28,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: R.maxForm),
              child: tablet
                  ? Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: context.c.bg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: context.c.border),
                      ),
                      child: form,
                    )
                  : form,
            ),
          ),
        ),
      ),
    );
  }
}

/// Columna del formulario: logo + titulo + campos.
class _AuthForm extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool showLogo;
  final List<Widget> children;

  const _AuthForm({
    required this.title,
    required this.subtitle,
    required this.showLogo,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final short = R.isShort(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showLogo && !short) ...[
          const Center(child: AuthLogo()),
          const SizedBox(height: 20),
        ],
        Text(
          title,
          textAlign: showLogo ? TextAlign.center : TextAlign.left,
          style: TextStyle(
            fontSize: R.scale(context, 27),
            fontWeight: FontWeight.w800,
            color: context.c.textMain,
            letterSpacing: -0.6,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: showLogo ? TextAlign.center : TextAlign.left,
          style: TextStyle(
            color: context.c.textSub,
            fontSize: 14.5,
            height: 1.35,
          ),
        ),
        SizedBox(height: short ? 20 : 30),
        ...children,
      ],
    );
  }
}

/// Panel de marca de la version escritorio: negro con el acento naranja.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        // Degradado sobre el color de marca: en oscuro un panel plano del
        // mismo tono que el formulario no se distinguiria.
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.c.brand,
            Color.alphaBlend(
                context.c.primary.withValues(alpha: 0.10), context.c.brand),
          ],
        ),
      ),
      child: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(56),
              child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: context.c.primary,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(Icons.pets, size: 40, color: context.c.onBrand),
          ),
          const SizedBox(height: 32),
          const Text(
            'AdoPet',
            style: TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.2,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Encuentra a tu proxima mascota y conecta con\nlos refugios de tu ciudad.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 40),
          Container(height: 3, width: 64, color: context.c.primary),
        ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Marca de la app: cuadrado redondeado con degradado naranja.
class AuthLogo extends StatelessWidget {
  const AuthLogo({super.key});

  @override
  Widget build(BuildContext context) {
    final size = R.isCompact(context) ? 66.0 : 78.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [context.c.primary, context.c.primaryDeep],
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: context.c.primary.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Icon(Icons.pets, size: size * 0.44, color: Colors.white),
    );
  }
}

/// Separador con una palabra en medio: campos arriba, enlace abajo.
class AuthDivider extends StatelessWidget {
  final String label;
  const AuthDivider({super.key, this.label = 'o'});

  @override
  Widget build(BuildContext context) {
    final linea = Expanded(child: Divider(color: context.c.border, height: 1));
    return Row(
      children: [
        linea,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            label,
            style: TextStyle(
              color: context.c.textSub,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        linea,
      ],
    );
  }
}

class AuthField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;

  /// Etiqueta sobre el campo. Si se omite se usa el hint.
  final String? label;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final bool autocorrect;
  final bool enabled;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  /// Pistas para el gestor de contraseñas del navegador o del sistema.
  final List<String>? autofillHints;

  const AuthField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.label,
    this.obscure = false,
    this.onToggleObscure,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.autocorrect = true,
    this.enabled = true,
    this.textInputAction,
    this.onSubmitted,
    this.autofillHints,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 7),
          child: Text(
            label ?? hint,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.c.textMain,
            ),
          ),
        ),
        TextField(
          controller:         controller,
          obscureText:        obscure,
          keyboardType:       keyboardType,
          textCapitalization: textCapitalization,
          autocorrect:        autocorrect,
          enabled:            enabled,
          textInputAction:    textInputAction,
          autofillHints:      autofillHints,
          onSubmitted:        onSubmitted,
          style: TextStyle(fontSize: 15, color: context.c.textMain),
          decoration: InputDecoration(
            hintText:   hint,
            prefixIcon: Icon(icon, size: 20),
            suffixIcon: onToggleObscure != null
                ? IconButton(
                    icon: Icon(
                      obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                    ),
                    tooltip: obscure ? 'Mostrar' : 'Ocultar',
                    onPressed: onToggleObscure,
                  )
                : null,
            constraints: const BoxConstraints(minHeight: 52),
          ),
        ),
      ],
    );
  }
}

class AuthErrorBanner extends StatelessWidget {
  final String message;
  const AuthErrorBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    // Aparece con un desvanecido: antes el formulario pegaba un salto.
    return TweenAnimationBuilder<double>(
      key: ValueKey(message),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 8 * (1 - v)), child: child),
      ),
      child: _contenido(context),
    );
  }

  Widget _contenido(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: context.c.danger.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(color: context.c.danger.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: context.c.danger, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: context.c.danger,
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Aviso neutro (negro sobre casi blanco), para informacion secundaria.
class AuthInfoBanner extends StatelessWidget {
  final String message;
  final IconData icon;

  const AuthInfoBanner({
    super.key,
    required this.message,
    this.icon = Icons.info_outline,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: context.c.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(color: context.c.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: context.c.textSub),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                color: context.c.textSub,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AuthPrimaryButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback? onPressed;

  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: R.isWide(context) ? 50 : 52,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        child: loading
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.4, color: Colors.white),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}

class AuthLinkText extends StatelessWidget {
  final String prefix;
  final String link;
  final VoidCallback? onPressed;

  const AuthLinkText({
    super.key,
    required this.prefix,
    required this.link,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
        child: RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: TextStyle(fontSize: 14, color: context.c.textSub),
            children: [
              TextSpan(text: prefix),
              TextSpan(
                text: link,
                style: TextStyle(
                  color: context.c.primaryDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Separador vertical uniforme entre campos del formulario.
class AuthGap extends StatelessWidget {
  final double factor;
  const AuthGap({super.key, this.factor = 1});

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: (R.isShort(context) ? 12 : 16) * factor);
}
