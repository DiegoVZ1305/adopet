import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Modo de tema elegido. Por defecto sigue al del sistema.
final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void set(ThemeMode mode) => state = mode;

  /// Alterna entre claro y oscuro. Desde `system` salta al contrario de lo
  /// que se esta viendo ahora mismo.
  void toggle(Brightness actual) => state =
      actual == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
}
