import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/pet_labels.dart';
import '../../../data/models/pet.dart';
import '../../../data/services/pet_service.dart';
import '../../../data/services/storage_service.dart';
import '../../widgets/common.dart';

/// Formulario de alta y edicion de mascota.
///
/// Estaba escrito dos veces, casi identico, en el panel de admin y en las
/// mascotas del refugio. Vive aqui una sola vez; [pet] nulo significa alta.
Future<bool> showPetFormSheet(
  BuildContext context, {
  Pet? pet,
  PetService? petService,
  StorageService? storage,
}) async {
  final guardado = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 620),
    backgroundColor: context.c.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _PetFormSheet(
      pet: pet,
      petService: petService ?? PetService(),
      storage: storage ?? StorageService(),
    ),
  );
  return guardado ?? false;
}

class _PetFormSheet extends StatefulWidget {
  final Pet? pet;
  final PetService petService;
  final StorageService storage;

  const _PetFormSheet({
    required this.pet,
    required this.petService,
    required this.storage,
  });

  @override
  State<_PetFormSheet> createState() => _PetFormSheetState();
}

class _PetFormSheetState extends State<_PetFormSheet> {
  static const int _maxFotos = 5;

  late final _nameCtrl  = TextEditingController(text: widget.pet?.name);
  late final _breedCtrl = TextEditingController(text: widget.pet?.breed);
  late final _descCtrl  = TextEditingController(text: widget.pet?.description);
  late final _ageCtrl   =
      TextEditingController(text: widget.pet?.ageMonths?.toString());

  late String _species = widget.pet?.species ?? 'dog';
  late String _gender  = widget.pet?.gender ?? 'male';
  late final List<String> _images = [
    if (widget.pet?.imageUrl?.isNotEmpty ?? false) widget.pet!.imageUrl!,
    ...?widget.pet?.extraImages,
  ];

  bool _uploading = false;
  bool _saving    = false;
  String? _error;

  bool get _esAlta => widget.pet == null;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _breedCtrl.dispose();
    _descCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  Future<void> _addImage() async {
    final file = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 1200);
    if (file == null || !mounted) return;

    setState(() => _uploading = true);
    try {
      final url = await widget.storage.uploadPetImage(
        await file.readAsBytes(),
        file.name.split('.').last,
      );
      if (!mounted) return;
      setState(() {
        _images.add(url);
        _uploading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _error = 'No se pudo subir la foto: $e';
      });
    }
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'El nombre es obligatorio');
      return;
    }

    setState(() {
      _saving = true;
      _error  = null;
    });

    // La primera foto es la portada; el resto va a la galeria.
    final portada = _images.isNotEmpty ? _images.first : null;
    final extras  = _images.length > 1 ? _images.sublist(1) : <String>[];
    final breed   = _breedCtrl.text.trim();
    final desc    = _descCtrl.text.trim();

    try {
      if (_esAlta) {
        await widget.petService.createPet(
          name:        name,
          species:     _species,
          breed:       breed.isEmpty ? null : breed,
          ageMonths:   int.tryParse(_ageCtrl.text),
          gender:      _gender,
          description: desc.isEmpty ? null : desc,
          imageUrl:    portada,
          extraImages: extras,
        );
      } else {
        await widget.petService.updatePet(
          petId:       widget.pet!.id,
          name:        name,
          species:     _species,
          breed:       breed.isEmpty ? null : breed,
          ageMonths:   int.tryParse(_ageCtrl.text),
          gender:      _gender,
          description: desc.isEmpty ? null : desc,
          imageUrl:    portada,
          extraImages: extras,
        );
      }
      // Solo se cierra si guardo bien.
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error  = 'Error al guardar: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _esAlta ? 'Agregar mascota' : 'Editar mascota',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Cerrar',
                  onPressed: _saving ? null : () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),

            _galeria(),
            const SizedBox(height: 12),

            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'Nombre *',
                prefixIcon: Icon(Icons.pets),
              ),
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                for (final s in PetLabels.speciesCodes) ...[
                  if (s != PetLabels.speciesCodes.first)
                    const SizedBox(width: 6),
                  Expanded(
                    child: SelectButton(
                      label: PetLabels.species(s),
                      selected: _species == s,
                      selectedColor: context.c.primary,
                      onTap: _saving ? null : () => setState(() => _species = s),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: SelectButton(
                    label: 'Macho',
                    selected: _gender == 'male',
                    selectedColor: context.c.ink,
                    onTap:
                        _saving ? null : () => setState(() => _gender = 'male'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SelectButton(
                    label: 'Hembra',
                    selected: _gender == 'female',
                    selectedColor: context.c.primary,
                    onTap: _saving
                        ? null
                        : () => setState(() => _gender = 'female'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _breedCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(hintText: 'Raza'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _ageCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(hintText: 'Edad (meses)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            TextField(
              controller: _descCtrl,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Descripción'),
            ),

            if (_error != null) ...[
              const SizedBox(height: 10),
              _bannerError(_error!),
            ],

            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text(_esAlta ? 'Agregar mascota' : 'Guardar cambios'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _galeria() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Fotos',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(width: 6),
            Text('${_images.length}/$_maxFotos',
                style: TextStyle(color: context.c.textSub, fontSize: 11)),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 90,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (var i = 0; i < _images.length; i++) _miniatura(i),
              if (_uploading)
                Container(
                  width: 80,
                  height: 80,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: context.c.surface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Center(
                      child: CircularProgressIndicator(strokeWidth: 2)),
                ),
              if (_images.length < _maxFotos && !_uploading) _botonAgregar(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _miniatura(int idx) {
    return Container(
      width: 80,
      height: 80,
      margin: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: RemoteImage(
              url: _images[idx],
              width: 80,
              height: 80,
              placeholderIcon: Icons.broken_image,
              placeholderIconSize: 24,
            ),
          ),
          if (idx == 0)
            Positioned(
              bottom: 3,
              left: 3,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: context.c.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text('Principal',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 7,
                        fontWeight: FontWeight.bold)),
              ),
            ),
          Positioned(
            top: 2,
            right: 2,
            child: Material(
              color: context.c.textSub,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap:
                    _saving ? null : () => setState(() => _images.removeAt(idx)),
                child: const Padding(
                  padding: EdgeInsets.all(3),
                  child: Icon(Icons.close, color: Colors.white, size: 12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _botonAgregar() => Material(
        color: context.c.surface,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: _saving ? null : _addImage,
          child: SizedBox(
            width: 80,
            height: 80,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_a_photo_outlined,
                    color: context.c.textSub, size: 28),
                const SizedBox(height: 2),
                Text('Agregar',
                    style: TextStyle(color: context.c.textSub, fontSize: 10)),
              ],
            ),
          ),
        ),
      );

  Widget _bannerError(String msg) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.c.danger.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: context.c.danger.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: context.c.danger, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(msg,
                  style:
                      TextStyle(color: context.c.danger, fontSize: 13)),
            ),
          ],
        ),
      );
}
