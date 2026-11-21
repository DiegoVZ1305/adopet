import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/services/auth_service.dart';

/// Pantalla de marca al abrir la app.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const _duration = Duration(seconds: 2);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // La sesión ya está restaurada: main() espera a Supabase.initialize().
    _timer = Timer(_duration, _go);
  }

  void _go() {
    if (!mounted) return;
    final isAuth = AuthService().currentSession != null;
    context.go(isAuth ? '/home' : '/login');
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.c.bg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                color: context.c.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.pets, size: 58, color: Colors.white),
            ),
            const SizedBox(height: 26),
            Text(
              'AdoPet',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                color: context.c.textMain,
                letterSpacing: -0.8,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Encuentra tu mejor amigo',
              style: TextStyle(color: context.c.textSub, fontSize: 15),
            ),
            const SizedBox(height: 36),
            const SizedBox(
              width: 120,
              child: LinearProgressIndicator(minHeight: 3),
            ),
          ],
        ),
      ),
    );
  }
}
