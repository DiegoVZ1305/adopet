import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/pet_labels.dart';
import '../../data/models/pet.dart';
import 'common.dart';

class PetCard extends StatelessWidget {
  final Pet pet;
  final VoidCallback? onTap;

  const PetCard({super.key, required this.pet, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.c.card,
      borderRadius: BorderRadius.circular(16),
      elevation: 3,
      shadowColor: context.c.shadow,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Imagen
            Expanded(
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RemoteImage(
                      url: pet.imageUrl,
                      placeholderIconSize: 48,
                    ),
                    // Overlay semitransparente + badge cuando está adoptado
                    if (pet.isAdopted) ...[
                      const ColoredBox(color: Color(0x66000000)),
                      const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.favorite,
                                color: Colors.white, size: 28),
                            SizedBox(height: 4),
                            Text(
                              'Adoptado',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // Info
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          pet.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(PetLabels.speciesIcon(pet.species),
                          size: 15, color: context.c.textSub),
                    ],
                  ),
                  const SizedBox(height: 2),
                  if (pet.breed != null)
                    Text(
                      pet.breed!,
                      style: TextStyle(color: context.c.textSub, fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _Tag(
                        label: pet.ageLabel,
                        color: context.c.primary,
                      ),
                      if (pet.gender != null)
                        _Tag(
                          label: PetLabels.gender(pet.gender),
                          color: pet.gender == 'male'
                              ? context.c.ink
                              : context.c.primary,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;

  const _Tag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
            color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
