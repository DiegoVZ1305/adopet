import 'package:adoptapet/core/theme/app_theme.dart';
import 'package:adoptapet/core/utils/responsive.dart';
import 'package:adoptapet/data/models/pet.dart';
import 'package:adoptapet/data/models/shelter.dart';
import 'package:adoptapet/presentation/widgets/action_buttons.dart';
import 'package:adoptapet/presentation/widgets/common.dart';
import 'package:adoptapet/presentation/widgets/pet_card.dart';
import 'package:adoptapet/presentation/widgets/shelter_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Los tres dispositivos que tiene que soportar la app, mas un telefono
/// pequeño, que es donde se desborda todo.
const _sizes = <String, Size>{
  'telefono pequeno': Size(320, 568),
  'telefono':         Size(390, 844),
  'tablet':           Size(834, 1112),
  'escritorio':       Size(1440, 900),
};

const _pet = Pet(
  id: 'p1',
  name: 'Nombre bastante largo para una mascota',
  species: 'dog',
  breed: 'Pastor alemán de pelo largo',
  ageMonths: 18,
  gender: 'female',
  description: 'Una descripción larga que debería recortarse sin romper nada.',
);

const _shelter = Shelter(
  id: 's1',
  name: 'Refugio Patitas Felices de Cochabamba',
  description: 'Un refugio con una descripción larga para forzar el recorte.',
  address: 'Av. América 123, Cochabamba, Bolivia',
  phone: '+591 4 1234567',
  latitude: -17.39,
  longitude: -66.15,
  petCount: 12,
);

/// Renderiza [child] a [size] y falla si hay desborde o excepción.
Future<void> _render(WidgetTester tester, Size size, Widget child) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: child),
    ),
  );
  await tester.pump();

  expect(tester.takeException(), isNull);
}

void main() {
  group('tarjetas en la cuadricula', () {
    for (final entry in _sizes.entries) {
      testWidgets('PetCard entra en ${entry.key}', (tester) async {
        // Mismo ancho de celda que daria el grid real en ese tamaño.
        final cols = switch (entry.value.width) {
          >= 1400 => 5,
          >= 1100 => 4,
          >= 580  => 3,
          _       => 2,
        };
        final cell = (entry.value.width - 32 - 12 * (cols - 1)) / cols;

        await _render(
          tester,
          entry.value,
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: cell,
              // Alto exacto que le da el grid: childAspectRatio 0.72.
              height: cell / 0.72,
              child: const PetCard(pet: _pet),
            ),
          ),
        );
      });
    }

    testWidgets('ShelterCard entra a lo ancho de un telefono', (tester) async {
      await _render(
        tester,
        const Size(320, 568),
        const Align(
          alignment: Alignment.topLeft,
          child: ShelterCard(shelter: _shelter),
        ),
      );
    });
  });

  group('piezas compartidas', () {
    for (final entry in _sizes.entries) {
      testWidgets('EmptyState y ErrorState en ${entry.key}', (tester) async {
        await _render(
          tester,
          entry.value,
          const Column(
            children: [
              Expanded(
                child: EmptyState(
                  icon: Icons.pets,
                  title: 'Sin resultados',
                  subtitle: 'Un subtítulo lo bastante largo como para ocupar '
                      'más de una línea en una pantalla estrecha.',
                ),
              ),
              Expanded(
                child: ErrorState(
                  title: 'Error al cargar datos',
                  message: 'Un mensaje de error largo que viene del servidor.',
                ),
              ),
            ],
          ),
        );
      });
    }

    testWidgets('StatCard no revienta con etiqueta larga', (tester) async {
      await _render(
        tester,
        const Size(320, 568),
        const Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 140,
            height: 130,
            child: StatCard(
              icon: Icons.people_outline,
              label: 'Solicitudes pendientes',
              value: '1234',
              color: AppTheme.primary,
            ),
          ),
        ),
      );
    });

    testWidgets('SelectButton recorta en lugar de desbordar', (tester) async {
      await _render(
        tester,
        const Size(320, 568),
        const Row(
          children: [
            Expanded(
              child: SelectButton(
                label: 'Una etiqueta larguísima',
                selected: true,
                selectedColor: AppTheme.primary,
              ),
            ),
            Expanded(
              child: SelectButton(
                label: 'Otra etiqueta larguísima',
                selected: false,
                selectedColor: AppTheme.ink,
              ),
            ),
          ],
        ),
      );
    });

    testWidgets('RemoteImage sin url muestra el marcador', (tester) async {
      await _render(
        tester,
        const Size(390, 844),
        const SizedBox(
          width: 100,
          height: 100,
          child: RemoteImage(url: null),
        ),
      );
      expect(find.byType(ImagePlaceholder), findsOneWidget);
    });
  });

  group('ActionButtons', () {
    testWidgets('en telefono apila los botones en vertical', (tester) async {
      await _render(
        tester,
        const Size(360, 640),
        ActionButtons(
          children: [
            OutlinedButton(onPressed: () {}, child: const Text('Rechazar')),
            ElevatedButton(onPressed: () {}, child: const Text('Aprobar')),
          ],
        ),
      );

      final rechazar = tester.getRect(find.text('Rechazar'));
      final aprobar  = tester.getRect(find.text('Aprobar'));
      // Apilados: el principal arriba, el secundario debajo.
      expect(aprobar.top, lessThan(rechazar.top));
    });

    testWidgets('en escritorio los reparte en una fila', (tester) async {
      await _render(
        tester,
        const Size(1440, 900),
        ActionButtons(
          children: [
            OutlinedButton(onPressed: () {}, child: const Text('Rechazar')),
            ElevatedButton(onPressed: () {}, child: const Text('Aprobar')),
          ],
        ),
      );

      final rechazar = tester.getRect(find.text('Rechazar'));
      final aprobar  = tester.getRect(find.text('Aprobar'));
      expect(rechazar.top, aprobar.top);
      expect(rechazar.left, lessThan(aprobar.left));
    });

    testWidgets('tres acciones con icono caben en el panel del mapa',
        (tester) async {
      await _render(
        tester,
        const Size(390, 844),
        ActionButtons(
          stackBelow: 640,
          children: [
            OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.volunteer_activism, size: 18),
              label: const Text('Donar'),
            ),
            OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.directions, size: 18),
              label: const Text('Cómo llegar'),
            ),
            ElevatedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.arrow_forward, size: 18),
              label: const Text('Ver detalle'),
            ),
          ],
        ),
      );
    });
  });

  group('breakpoints', () {
    testWidgets('cada ancho cae en el tramo que le toca', (tester) async {
      for (final entry in {
        320.0:  ('movil', 2),
        390.0:  ('movil', 2),
        834.0:  ('tablet', 3),
        1440.0: ('escritorio', 5),
      }.entries) {
        late BuildContext ctx;
        tester.view.physicalSize = Size(entry.key, 900);
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(MaterialApp(
          home: Builder(builder: (c) {
            ctx = c;
            return const SizedBox();
          }),
        ));

        final esperado = entry.value.$1;
        expect(
          esperado == 'movil'
              ? !R.isWide(ctx)
              : esperado == 'tablet'
                  ? R.isTablet(ctx)
                  : R.isDesktop(ctx),
          isTrue,
          reason: 'ancho ${entry.key} deberia ser $esperado',
        );
        expect(R.petCols(ctx), entry.value.$2);
      }
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    });
  });
}
