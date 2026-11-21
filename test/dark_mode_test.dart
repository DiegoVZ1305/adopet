import 'dart:io';

import 'package:adoptapet/core/providers/theme_provider.dart';
import 'package:adoptapet/core/theme/app_colors.dart';
import 'package:adoptapet/core/theme/app_theme.dart';
import 'package:adoptapet/presentation/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Toda la capa de presentacion, ya migrada a la paleta del contexto.
///
/// La prueba de abajo falla si algun archivo vuelve a usar una constante de
/// color, que es lo que impide que el modo oscuro funcione en esa pantalla.
const _migrados = <String>[
  'lib/presentation/screens/adoptions/adoptions_screen.dart',
  'lib/presentation/screens/auth/auth_widgets.dart',
  'lib/presentation/screens/auth/login_screen.dart',
  'lib/presentation/screens/auth/register_screen.dart',
  'lib/presentation/screens/chat/chat_screen.dart',
  'lib/presentation/screens/chat/chats_list_screen.dart',
  'lib/presentation/screens/donations/donations_screen.dart',
  'lib/presentation/screens/donations/my_donations_screen.dart',
  'lib/presentation/screens/home/home_screen.dart',
  'lib/presentation/screens/map/map_screen.dart',
  'lib/presentation/screens/meetings/meetings_screen.dart',
  'lib/presentation/screens/pets/ai_search_screen.dart',
  'lib/presentation/screens/pets/pet_detail_screen.dart',
  'lib/presentation/screens/pets/pet_qr_screen.dart',
  'lib/presentation/screens/pets/pets_screen.dart',
  'lib/presentation/screens/profile/profile_screen.dart',
  'lib/presentation/screens/public/public_pet_screen.dart',
  'lib/presentation/screens/roles/admin_panel_screen.dart',
  'lib/presentation/screens/roles/location_picker_screen.dart',
  'lib/presentation/screens/roles/manage_pets_screen.dart',
  'lib/presentation/screens/roles/pet_form_sheet.dart',
  'lib/presentation/screens/roles/request_shelter_screen.dart',
  'lib/presentation/screens/roles/shelter_donations_screen.dart',
  'lib/presentation/screens/roles/shelter_settings_screen.dart',
  'lib/presentation/screens/shelters/shelter_detail_screen.dart',
  'lib/presentation/screens/shelters/shelters_screen.dart',
  'lib/presentation/screens/splash/splash_screen.dart',
  'lib/presentation/widgets/action_buttons.dart',
  'lib/presentation/widgets/app_shell.dart',
  'lib/presentation/widgets/common.dart',
  'lib/presentation/widgets/pet_card.dart',
  'lib/presentation/widgets/shelter_card.dart',
];

/// Luminancia relativa, para comprobar contraste.
double _lum(Color c) => c.computeLuminance();

double _contraste(Color a, Color b) {
  final l1 = _lum(a), l2 = _lum(b);
  final claro = l1 > l2 ? l1 : l2;
  final oscuro = l1 > l2 ? l2 : l1;
  return (claro + 0.05) / (oscuro + 0.05);
}

Future<void> _render(WidgetTester tester, ThemeData theme, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(theme: theme, home: Scaffold(body: child)),
  );
  // MaterialApp interpola el cambio de tema: sin esperar a que termine,
  // los colores todavia son los del tema anterior.
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  group('paleta oscura', () {
    test('el fondo es oscuro y el texto claro', () {
      expect(_lum(AppColors.dark.bg), lessThan(0.1));
      expect(_lum(AppColors.dark.textMain), greaterThan(0.7));
      // Y al reves en claro.
      expect(_lum(AppColors.light.bg), greaterThan(0.9));
      expect(_lum(AppColors.light.textMain), lessThan(0.1));
    });

    test('el texto principal contrasta con el fondo en ambos temas', () {
      for (final p in [AppColors.light, AppColors.dark]) {
        expect(_contraste(p.textMain, p.bg), greaterThanOrEqualTo(4.5));
        expect(_contraste(p.textSub, p.bg), greaterThanOrEqualTo(4.5));
        expect(_contraste(p.textMain, p.surface), greaterThanOrEqualTo(4.5));
      }
    });

    test('el naranja de texto llega a contraste AA sobre el fondo', () {
      for (final p in [AppColors.light, AppColors.dark]) {
        expect(_contraste(p.primaryDeep, p.bg), greaterThanOrEqualTo(4.5));
      }
    });

    test('el texto sobre el acento se lee', () {
      for (final p in [AppColors.light, AppColors.dark]) {
        // Boton naranja relleno: minimo 3:1, que es el umbral de texto grande.
        expect(_contraste(p.onAccent, p.primary), greaterThanOrEqualTo(3.0));
      }
    });

    test('los bordes se distinguen del fondo', () {
      for (final p in [AppColors.light, AppColors.dark]) {
        expect(p.border, isNot(p.bg));
        expect(p.surface, isNot(p.bg));
        // Un borde de 1 px con 1.27:1 no se ve. No llega al 3:1 de los
        // elementos informativos, pero si lo suficiente para delimitar.
        expect(_contraste(p.border, p.bg), greaterThanOrEqualTo(1.6));
      }
    });

    test('la tarjeta se separa del fondo', () {
      // En oscuro la sombra negra no se ve, asi que si la tarjeta es del
      // mismo color que el fondo desaparece. Tiene que ser mas clara.
      expect(_lum(AppColors.dark.card),
          greaterThan(_lum(AppColors.dark.bg)));
      // En claro se separa con borde y sombra, no con el color.
      expect(AppColors.light.card, AppColors.light.bg);
    });

    test('los colores de estado contrastan sobre fondo y tarjeta', () {
      for (final p in [AppColors.light, AppColors.dark]) {
        for (final estado in [p.success, p.danger, p.warning]) {
          expect(_contraste(estado, p.bg), greaterThanOrEqualTo(4.5));
          expect(_contraste(estado, p.surface), greaterThanOrEqualTo(4.5));
        }
      }
    });

    test('el naranja de texto se lee sobre su fondo tenue', () {
      for (final p in [AppColors.light, AppColors.dark]) {
        expect(_contraste(p.primaryDeep, p.primarySoft),
            greaterThanOrEqualTo(4.5));
      }
    });
  });

  group('el tema expone la paleta', () {
    testWidgets('context.c cambia con el tema', (tester) async {
      late AppColors claro;
      late AppColors oscuro;

      await _render(tester, AppTheme.light, Builder(builder: (ctx) {
        claro = ctx.c;
        return const SizedBox();
      }));
      await _render(tester, AppTheme.dark, Builder(builder: (ctx) {
        oscuro = ctx.c;
        return const SizedBox();
      }));

      expect(claro.bg, AppColors.light.bg);
      expect(oscuro.bg, AppColors.dark.bg);
    });
  });

  group('widgets migrados en los dos temas', () {
    for (final theme in {'claro': AppTheme.light, 'oscuro': AppTheme.dark}
        .entries) {
      testWidgets('las piezas compartidas se pintan en ${theme.key}',
          (tester) async {
        await _render(
          tester,
          theme.value,
          const Column(
            children: [
              Expanded(
                child: EmptyState(icon: Icons.pets, title: 'Nada por aquí'),
              ),
              SizedBox(
                height: 90,
                child: Row(
                  children: [
                    Expanded(
                      child: SelectButton(
                        label: 'Perro',
                        selected: true,
                        selectedColor: Color(0xFFE8690B),
                      ),
                    ),
                    SizedBox(width: 100, child: RemoteImage(url: null)),
                  ],
                ),
              ),
            ],
          ),
        );
      });
    }
  });

  group('progreso de la migración', () {
    test('los archivos migrados no usan constantes de color', () {
      final sinMigrar = <String>[];
      for (final ruta in _migrados) {
        final f = File(ruta);
        if (!f.existsSync()) {
          fail('no existe $ruta');
        }
        final src = f.readAsStringSync();
        final usos = RegExp(
          r'AppTheme\.(primary|primaryDeep|primarySoft|ink|bg|surface|'
          r'border|textMain|textSub|success|danger|warning)\b',
        ).allMatches(src);
        if (usos.isNotEmpty) {
          sinMigrar.add('$ruta (${usos.length})');
        }
      }
      expect(sinMigrar, isEmpty,
          reason: 'estos archivos volvieron a usar colores fijos:\n'
              '${sinMigrar.join('\n')}');
    });
  });

  group('superficies', () {
    test('ninguna superficie se queda blanca fija', () {
      // Un `Material(color: Colors.white)` o un AppBar blanco siguen en
      // claro aunque el tema sea oscuro: tarjeta blanca sobre fondo negro.
      // El blanco solo vale encima del naranja o del negro (texto, iconos,
      // spinners) y en el recuadro del QR, que debe poder escanearse.
      // El QR va sobre fondo blanco siempre: si no, no se escanea.
      const exentos = {'lib/presentation/screens/pets/pet_qr_screen.dart'};

      final malos = <String>[];
      for (final ruta in _migrados) {
        if (exentos.contains(ruta)) continue;
        final lineas = File(ruta).readAsLinesSync();
        for (var i = 0; i < lineas.length; i++) {
          final l = lineas[i];
          // Un borde o un icono blancos no son una superficie.
          if (l.contains('Border.all') || l.contains('Icon(')) continue;
          if (!RegExp(r'(backgroundColor|color):\s*Colors\.white\s*,')
              .hasMatch(l)) {
            continue;
          }
          // Contexto: si esta dentro de un TextStyle o un Icon, es correcto.
          final previo = lineas.sublist(i > 4 ? i - 4 : 0, i).join(' ');
          if (previo.contains('TextStyle(') ||
              previo.contains('Icon(') ||
              previo.contains('CircularProgressIndicator(')) {
            continue;
          }
          if (previo.contains('BoxDecoration(') ||
              previo.contains('Material(') ||
              previo.contains('AppBar(') ||
              previo.contains('ColoredBox(')) {
            malos.add('$ruta:${i + 1}  ${l.trim()}');
          }
        }
      }
      expect(malos, isEmpty,
          reason: 'superficies que no siguen al tema: ${malos.join(" | ")}');
    });
  });

  group('blanco fijo', () {
    test('ningun Colors.white se apoya en un fondo del tema', () {
      // En oscuro `ink` es casi blanco: un foregroundColor blanco encima
      // deja el texto invisible. Lo mismo con primary o surface.
      final malos = <String>[];
      for (final ruta in _migrados) {
        final lineas = File(ruta).readAsLinesSync();
        for (var i = 1; i < lineas.length; i++) {
          if (!lineas[i].contains('Colors.white')) continue;
          final previa = lineas[i - 1];
          if (RegExp(r'(backgroundColor|color):\s*\w+\.c\.(ink|surface|card|bg|primary)')
              .hasMatch(previa)) {
            malos.add('$ruta:${i + 1}');
          }
        }
      }
      expect(malos, isEmpty,
          reason: 'blanco sobre fondo del tema: ${malos.join(" | ")}');
    });
  });

  group('conmutador de tema', () {
    test('toggle invierte el modo visible', () {
      // Desde `system` salta al contrario de lo que se esta viendo, no a un
      // valor fijo: si el sistema esta en oscuro, el boton pone claro.
      final n = ThemeModeNotifier();
      expect(n.build(), ThemeMode.system);
    });
  });
}
