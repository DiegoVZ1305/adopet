import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';

class AppShell extends StatelessWidget {
  final Widget child;
  final String location;

  const AppShell({
    super.key,
    required this.child,
    required this.location,
  });

  // Destinos de navegación
  static const _items = [
    _NavItem('/home',     Icons.home_outlined,      Icons.home,         'Inicio'),
    _NavItem('/pets',     Icons.pets_outlined,       Icons.pets,         'Mascotas'),
    _NavItem('/shelters', Icons.home_work_outlined,  Icons.home_work,    'Refugios'),
    _NavItem('/map',      Icons.map_outlined,        Icons.map,          'Mapa'),
    _NavItem('/chats',    Icons.chat_bubble_outline, Icons.chat_bubble,  'Mensajes'),
  ];

  int get _selectedIndex {
    for (var i = 0; i < _items.length; i++) {
      final path = _items[i].path;
      if (location == path || location.startsWith('$path/')) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final extended = R.isDesktop(context);
    final idx      = _selectedIndex;

    if (R.isWide(context)) {
      // Desktop / Tablet
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              extended:      extended,
              minWidth:      76,
              minExtendedWidth: 212,
              selectedIndex: idx,
              onDestinationSelected: (i) => context.go(_items[i].path),
              labelType: extended
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              // Logo como leading del rail
              leading: Padding(
                padding: const EdgeInsets.fromLTRB(0, 18, 0, 12),
                child: extended
                    ? Row(
                        children: [
                          const SizedBox(width: 4),
                          const _Logo(),
                          const SizedBox(width: 10),
                          Text(
                            'AdoPet',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: context.c.textMain,
                              fontSize: 17,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ],
                      )
                    : const _Logo(),
              ),
              destinations: _items
                  .map((n) => NavigationRailDestination(
                        icon:         Icon(n.icon),
                        selectedIcon: Icon(n.selectedIcon),
                        label:        Text(n.label),
                      ))
                  .toList(),
            ),
            VerticalDivider(
                width: 1, thickness: 1, color: context.c.border),
            Expanded(child: child),
          ],
        ),
      );
    }

    // Móvil
    return Scaffold(
      body: child,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.c.border)),
        ),
        child: NavigationBar(
          selectedIndex: idx,
          onDestinationSelected: (i) => context.go(_items[i].path),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: _items
              .map((n) => NavigationDestination(
                    icon:         Icon(n.icon),
                    selectedIcon: Icon(n.selectedIcon),
                    label:        n.label,
                  ))
              .toList(),
        ),
      ),
    );
  }
}

/// Marca de la app en el rail: cuadrado naranja con la huella en blanco.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: context.c.primary,
          borderRadius: BorderRadius.circular(9),
        ),
        child: const Icon(Icons.pets, color: Colors.white, size: 19),
      );
}

class _NavItem {
  final String   path;
  final IconData icon;
  final IconData selectedIcon;
  final String   label;

  const _NavItem(this.path, this.icon, this.selectedIcon, this.label);
}
