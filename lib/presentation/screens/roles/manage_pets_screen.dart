import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/pet_labels.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/pet.dart';
import '../../../data/services/pet_service.dart';
import '../../widgets/common.dart';
import 'pet_form_sheet.dart';

class ManagePetsScreen extends ConsumerStatefulWidget {
  const ManagePetsScreen({super.key});
  @override
  ConsumerState<ManagePetsScreen> createState() => _ManagePetsScreenState();
}

class _ManagePetsScreenState extends ConsumerState<ManagePetsScreen> {
  late final _petService = PetService();
  late Future<List<Pet>> _petsFuture;
  bool _showAdopted = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final future = _petService.getMyPets();
    setState(() { _petsFuture = future; });
  }

  Future<void> _showPetDialog({Pet? pet}) async {
    final guardado = await showPetFormSheet(context, pet: pet);
    if (guardado && mounted) _load();
  }

  Future<void> _toggleAdopted(Pet pet) async {
    try {
      await Supabase.instance.client
          .from('pets')
          .update({'is_adopted': !pet.isAdopted})
          .eq('id', pet.id);
      if (mounted) _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _deletePet(Pet pet) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar mascota'),
        content: Text('¿Eliminar a ${pet.name}? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: ctx.c.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await _petService.deletePet(pet.id);
        if (mounted) _load();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error al eliminar: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis mascotas'),
        actions: [
          TextButton.icon(
            onPressed: () => setState(() => _showAdopted = !_showAdopted),
            icon: Icon(
              _showAdopted ? Icons.visibility : Icons.visibility_off,
              size: 18,
              color: context.c.ink,
            ),
            label: Text(
              _showAdopted ? 'Todas' : 'Disponibles',
              style: TextStyle(color: context.c.ink, fontSize: 13),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showPetDialog(),
        backgroundColor: context.c.primary,
        foregroundColor: context.c.onAccent,
        icon: const Icon(Icons.add),
        label: const Text('Agregar'),
      ),
      body: FutureBuilder<List<Pet>>(
        future: _petsFuture,
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: ErrorState(
                title: 'Error al cargar mascotas',
                message: '${snap.error}',
                onRetry: _load,
              ),
            );
          }
          final allPets = snap.data ?? [];
          final pets = _showAdopted
              ? allPets
              : allPets.where((p) => !p.isAdopted).toList();
          if (pets.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.pets, size: 64, color: context.c.textSub),
                  const SizedBox(height: 12),
                  Text('Aún no tienes mascotas registradas',
                      style: TextStyle(color: context.c.textSub)),
                ],
              ),
            );
          }
          return R.constrain(
            ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: pets.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _PetManageCard(
                pet: pets[i],
                onEdit:          () => _showPetDialog(pet: pets[i]),
                onDelete:        () => _deletePet(pets[i]),
                onToggleAdopted: () => _toggleAdopted(pets[i]),
              ),
            ),
            maxWidth: 820,
          );
        },
      ),
    );
  }
}

class _PetManageCard extends StatelessWidget {
  final Pet pet;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleAdopted;

  const _PetManageCard({
    required this.pet,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleAdopted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.c.card,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: context.c.shadow,
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(14)),
            child: SizedBox(
              width: 90,
              height: 90,
              child: RemoteImage(url: pet.imageUrl, width: 90, height: 90),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(pet.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                      ),
                      if (pet.isAdopted)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: context.c.ink.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text('Adoptado',
                              style: TextStyle(
                                  color: context.c.ink,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                  Row(
                    children: [
                      Icon(PetLabels.speciesIcon(pet.species),
                          size: 13, color: context.c.textSub),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(pet.breed ?? PetLabels.species(pet.species),
                            style: TextStyle(
                                color: context.c.textSub, fontSize: 13),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(pet.ageLabel,
                      style: TextStyle(
                          color: context.c.textSub, fontSize: 12)),
                ],
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(
                  pet.isAdopted
                      ? Icons.favorite
                      : Icons.favorite_border,
                  color: pet.isAdopted
                      ? context.c.ink
                      : context.c.textSub,
                  size: 20,
                ),
                tooltip: pet.isAdopted
                    ? 'Marcar disponible'
                    : 'Marcar adoptado',
                onPressed: onToggleAdopted,
              ),
              IconButton(
                icon: Icon(Icons.edit_outlined,
                    color: context.c.primary, size: 20),
                onPressed: onEdit,
              ),
              IconButton(
                icon: Icon(Icons.delete_outline,
                    color: context.c.danger, size: 20),
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

