import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/shelter.dart';
import 'common.dart';

class ShelterCard extends StatelessWidget {
  final Shelter shelter;

  const ShelterCard({super.key, required this.shelter});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.c.card,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      child: InkWell(
        onTap: () => context.push('/shelters/detail', extra: shelter),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: context.c.card,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: context.c.shadow,
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    // Icono o imagen del refugio
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: context.c.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: shelter.imageUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: RemoteImage(
                                url: shelter.imageUrl,
                                placeholderIcon: Icons.home_work_outlined,
                                placeholderIconSize: 28,
                              ),
                            )
                          : Icon(
                              Icons.home_work_outlined,
                              color: context.c.primary,
                              size: 28,
                            ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            shelter.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          if (shelter.address != null)
                            Text(
                              shelter.address!,
                              style: TextStyle(
                                color: context.c.textSub,
                                fontSize: 13,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    // Badge de mascotas disponibles
                    if (shelter.petCount != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: context.c.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.pets,
                                size: 12, color: context.c.primaryDeep),
                            const SizedBox(width: 4),
                            Text(
                              '${shelter.petCount}',
                              style: TextStyle(
                                color: context.c.primaryDeep,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              // Descripción
              if (shelter.description != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    shelter.description!,
                    style: TextStyle(
                      color: context.c.textSub,
                      fontSize: 14,
                      height: 1.5,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

              // Info chips
              if (shelter.phone != null || shelter.email != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Wrap(
                    spacing: 16,
                    children: [
                      if (shelter.phone != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.phone_outlined,
                                size: 13, color: context.c.textSub),
                            const SizedBox(width: 4),
                            Text(shelter.phone!,
                                style: TextStyle(
                                    color: context.c.textSub, fontSize: 13)),
                          ],
                        ),
                      if (shelter.email != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.email_outlined,
                                size: 13, color: context.c.textSub),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(shelter.email!,
                                  style: TextStyle(
                                      color: context.c.textSub, fontSize: 13),
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),

              const Divider(height: 1),

              // Botones
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    // Ver en mapa
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.push('/map'),
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: const Text('Ver en mapa'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: context.c.primary,
                          side: BorderSide(
                              color: context.c.primary, width: 1),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Donar
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            context.push('/donations', extra: shelter),
                        icon: const Icon(Icons.volunteer_activism, size: 18),
                        label: const Text('Donar'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.c.primary,
                          foregroundColor: context.c.onAccent,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
