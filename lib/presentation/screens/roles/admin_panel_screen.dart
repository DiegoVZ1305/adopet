import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/pet.dart';
import '../../../data/services/pet_service.dart';
import '../../../data/services/role_service.dart';
import '../../widgets/action_buttons.dart';
import '../../widgets/common.dart';
import 'pet_form_sheet.dart';

class AdminPanelScreen extends ConsumerStatefulWidget {
  const AdminPanelScreen({super.key});
  @override
  ConsumerState<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends ConsumerState<AdminPanelScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  late final _roleService = RoleService();
  late final _petService  = PetService();

  Map<String, int>          _stats    = {};
  List<Map<String, dynamic>> _requests = [];
  List<Map<String, dynamic>> _users    = [];
  List<Map<String, dynamic>> _allPets  = [];

  bool _loadingStats    = true;
  bool _loadingRequests = true;
  bool _loadingUsers    = true;
  bool _loadingPets     = true;

  String? _errorStats;
  String? _errorRequests;
  String? _errorUsers;
  String? _errorPets;

  // Filtro de mascotas
  String _petSearch  = '';
  String _petFilter  = 'all'; // all | available | adopted

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() => Future.wait([
        _loadStats(),
        _loadRequests(),
        _loadUsers(),
        _loadPets(),
      ]);

  Future<void> _loadStats() async {
    if (mounted) setState(() { _loadingStats = true; _errorStats = null; });
    try {
      final s = await _roleService.getStats();
      if (mounted) setState(() { _stats = s; _loadingStats = false; });
    } catch (e) {
      if (mounted) setState(() { _loadingStats = false; _errorStats = '$e'; });
    }
  }

  Future<void> _loadRequests() async {
    if (mounted) setState(() { _loadingRequests = true; _errorRequests = null; });
    try {
      final r = await _roleService.getPendingRequests();
      if (mounted) setState(() { _requests = r; _loadingRequests = false; });
    } catch (e) {
      if (mounted) setState(() { _loadingRequests = false; _errorRequests = '$e'; });
    }
  }

  Future<void> _loadUsers() async {
    if (mounted) setState(() { _loadingUsers = true; _errorUsers = null; });
    try {
      final u = await _roleService.getAllUsers();
      if (mounted) setState(() { _users = u; _loadingUsers = false; });
    } catch (e) {
      if (mounted) setState(() { _loadingUsers = false; _errorUsers = '$e'; });
    }
  }

  Future<void> _loadPets() async {
    if (mounted) setState(() { _loadingPets = true; _errorPets = null; });
    try {
      final p = await _petService.getAllPetsAdmin();
      if (mounted) setState(() { _allPets = p; _loadingPets = false; });
    } catch (e) {
      if (mounted) setState(() { _loadingPets = false; _errorPets = '$e'; });
    }
  }

  // Approve / Reject requests

  Future<void> _approve(String requestId) async {
    try {
      await _roleService.approveRequest(requestId);
      await Future.wait([_loadRequests(), _loadUsers(), _loadStats()]);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Refugio aprobado'),
            backgroundColor: context.c.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al aprobar: $e')),
        );
      }
    }
  }

  Future<void> _reject(String requestId) async {
    final noteCtrl = TextEditingController();
    final confirm  = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rechazar solicitud'),
        content: TextField(
          controller: noteCtrl,
          decoration: const InputDecoration(
            hintText: 'Motivo del rechazo (opcional)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: ctx.c.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Rechazar'),
          ),
        ],
      ),
    );
    noteCtrl.dispose();
    if (confirm == true) {
      try {
        await _roleService.rejectRequest(requestId,
            note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim());
        await _loadRequests();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Solicitud rechazada')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error al rechazar: $e')),
          );
        }
      }
    }
  }

  Future<void> _changeRole(String userId, String currentRole) async {
    final roles = ['adoptante', 'refugio', 'admin'];
    final selected = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Cambiar rol'),
        children: roles.map((r) => SimpleDialogOption(
          onPressed: () => Navigator.pop(ctx, r),
          child: Row(
            children: [
              Icon(_roleIcon(r), color: _roleColor(r), size: 20),
              const SizedBox(width: 12),
              Text(r, style: TextStyle(
                fontWeight: r == currentRole
                    ? FontWeight.bold : FontWeight.normal,
              )),
              if (r == currentRole) ...[
                const SizedBox(width: 8),
                Text('(actual)',
                    style: TextStyle(color: ctx.c.textSub, fontSize: 12)),
              ],
            ],
          ),
        )).toList(),
      ),
    );
    if (selected != null && selected != currentRole) {
      try {
        await _roleService.changeUserRole(userId, selected);
        await _loadUsers();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Rol cambiado a $selected')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error al cambiar rol: $e')),
          );
        }
      }
    }
  }

  // Delete pet

  Future<void> _deletePet(Map<String, dynamic> petMap) async {
    final name    = petMap['name'] as String? ?? 'esta mascota';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar mascota'),
        content: Text('¿Eliminar a $name? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: ctx.c.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await _petService.deletePet(petMap['id'] as String);
        await Future.wait([_loadPets(), _loadStats()]);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$name eliminado')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }

  // Edit pet dialog

  Future<void> _editPetDialog(Map<String, dynamic> petMap) async {
    final guardado = await showPetFormSheet(
      context,
      pet: Pet.fromJson(petMap),
      petService: _petService,
    );
    if (guardado && mounted) await _loadPets();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de administrador'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar todo',
            onPressed: _loadAll,
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: context.c.primary,
          unselectedLabelColor: context.c.textSub,
          indicatorColor: context.c.primary,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            const Tab(text: 'Resumen'),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Solicitudes'),
                  if (_requests.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: context.c.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${_requests.length}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Mascotas'),
                  const SizedBox(width: 6),
                  if (!_loadingPets)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: context.c.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${_allPets.length}',
                        style: TextStyle(
                            color: context.c.primaryDeep,
                            fontSize: 10,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                ],
              ),
            ),
            const Tab(text: 'Usuarios'),
          ],
        ),
      ),
      body: R.constrain(
        TabBarView(
          controller: _tabCtrl,
          children: [
            _statsTab(),
            _requestsTab(),
            _petsTab(),
            _usersTab(),
          ],
        ),
      ),
    );
  }

  // Tab 1: Estadísticas

  Widget _statsTab() {
    if (_loadingStats) return const Center(child: CircularProgressIndicator());
    if (_errorStats != null) return _errorView(_errorStats!, _loadStats);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Resumen general',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              mainAxisExtent: 130,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            children: [
              StatCard(
                label: 'Usuarios',
                value: '${_stats['users'] ?? 0}',
                icon: Icons.people_outline,
                color: context.c.ink,
              ),
              StatCard(
                label: 'Mascotas',
                value: '${_stats['pets'] ?? 0}',
                icon: Icons.pets,
                color: context.c.primary,
              ),
              StatCard(
                label: 'Refugios',
                value: '${_stats['shelters'] ?? 0}',
                icon: Icons.home_work_outlined,
                color: context.c.success,
              ),
              StatCard(
                label: 'Donaciones',
                value: '${_stats['donations'] ?? 0}',
                icon: Icons.volunteer_activism,
                color: context.c.ink,
              ),
              StatCard(
                label: 'Solicitudes pendientes',
                value: '${_stats['pending'] ?? 0}',
                icon: Icons.hourglass_top,
                color: context.c.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Tab 2: Solicitudes pendientes

  Widget _requestsTab() {
    if (_loadingRequests) return const Center(child: CircularProgressIndicator());
    if (_errorRequests != null) return _errorView(_errorRequests!, _loadRequests);
    if (_requests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, size: 64, color: context.c.textSub),
            const SizedBox(height: 12),
            Text('Sin solicitudes pendientes',
                style: TextStyle(color: context.c.textSub, fontSize: 16)),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _requests.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final req     = _requests[i];
        final profile = req['profiles'] as Map<String, dynamic>?;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.c.card,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: context.c.shadow,
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.c.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.home_work_outlined,
                        color: context.c.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(req['shelter_name'] as String,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                        if (profile?['full_name'] != null)
                          Text(profile!['full_name'] as String,
                              style: TextStyle(
                                  color: context.c.textSub, fontSize: 13)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: context.c.warning.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('Pendiente',
                        style: TextStyle(
                            color: context.c.warning,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              if (req['description'] != null) ...[
                const SizedBox(height: 10),
                Text(req['description'] as String,
                    style: TextStyle(color: context.c.textSub, fontSize: 14)),
              ],
              if (req['address'] != null) ...[
                const SizedBox(height: 6),
                Row(children: [
                  Icon(Icons.location_on_outlined,
                      size: 14, color: context.c.textSub),
                  const SizedBox(width: 4),
                  Text(req['address'] as String,
                      style: TextStyle(color: context.c.textSub, fontSize: 13)),
                ]),
              ],
              if (req['phone'] != null) ...[
                const SizedBox(height: 4),
                Row(children: [
                  Icon(Icons.phone_outlined, size: 14, color: context.c.textSub),
                  const SizedBox(width: 4),
                  Text(req['phone'] as String,
                      style: TextStyle(color: context.c.textSub, fontSize: 13)),
                ]),
              ],
              const SizedBox(height: 14),
              ActionButtons(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _reject(req['id'] as String),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Rechazar',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.c.danger,
                      side: BorderSide(color: context.c.danger),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _approve(req['id'] as String),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Aprobar',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: context.c.ink),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // Tab 3: Mascotas

  Widget _petsTab() {
    if (_loadingPets) return const Center(child: CircularProgressIndicator());
    if (_errorPets != null) return _errorView(_errorPets!, _loadPets);

    // Filtrar
    final filtered = _allPets.where((p) {
      final name    = (p['name'] as String? ?? '').toLowerCase();
      final species = (p['species'] as String? ?? '').toLowerCase();
      final shelter = ((p['shelters'] as Map?)?['name'] as String? ?? '').toLowerCase();
      final q       = _petSearch.toLowerCase();

      final matchSearch = q.isEmpty ||
          name.contains(q) || species.contains(q) || shelter.contains(q);

      final adopted = p['is_adopted'] as bool? ?? false;
      final matchFilter = _petFilter == 'all'
          ? true
          : _petFilter == 'adopted' ? adopted : !adopted;

      return matchSearch && matchFilter;
    }).toList();

    return Column(
      children: [
        // Barra de búsqueda + filtro
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Buscar por nombre, especie o refugio...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          BorderSide(color: context.c.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          BorderSide(color: context.c.border),
                    ),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _petSearch = v),
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                initialValue: _petFilter,
                onSelected: (v) => setState(() => _petFilter = v),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                      value: 'all',
                      child: Text('Todas')),
                  const PopupMenuItem(
                      value: 'available',
                      child: Text('Disponibles')),
                  const PopupMenuItem(
                      value: 'adopted',
                      child: Text('Adoptadas')),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: context.c.border),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.filter_list, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        _petFilter == 'all'
                            ? 'Todas'
                            : _petFilter == 'adopted'
                                ? 'Adoptadas'
                                : 'Disponibles',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        if (filtered.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.pets, size: 56, color: context.c.textSub),
                  const SizedBox(height: 12),
                  Text('No hay mascotas que mostrar',
                      style: TextStyle(color: context.c.textSub)),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _PetAdminCard(
                petMap: filtered[i],
                onEdit:   () => _editPetDialog(filtered[i]),
                onDelete: () => _deletePet(filtered[i]),
              ),
            ),
          ),
      ],
    );
  }

  // Tab 4: Usuarios

  Widget _usersTab() {
    if (_loadingUsers) return const Center(child: CircularProgressIndicator());
    if (_errorUsers != null) return _errorView(_errorUsers!, _loadUsers);
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _users.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final u    = _users[i];
        final role = u['role'] as String? ?? 'adoptante';
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 6),
          leading: CircleAvatar(
            backgroundColor: _roleColor(role).withValues(alpha: 0.15),
            child: Icon(_roleIcon(role), color: _roleColor(role), size: 20),
          ),
          title: Text(
            u['full_name'] as String? ?? 'Sin nombre',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(role,
              style: TextStyle(color: _roleColor(role), fontSize: 12)),
          trailing: IconButton(
            icon: Icon(Icons.edit_outlined, color: context.c.textSub),
            onPressed: () => _changeRole(u['id'] as String, role),
            tooltip: 'Cambiar rol',
          ),
        );
      },
    );
  }

  // Helpers

  Widget _errorView(String error, VoidCallback onRetry) {
    return ErrorState(
      title: 'Error al cargar datos',
      message: error,
      onRetry: onRetry,
    );
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'admin':   return context.c.ink;
      case 'refugio': return context.c.primary;
      default:        return context.c.success;
    }
  }

  IconData _roleIcon(String role) {
    switch (role) {
      case 'admin':   return Icons.admin_panel_settings;
      case 'refugio': return Icons.home_work_outlined;
      default:        return Icons.person_outline;
    }
  }
}

// Pet card para el admin

class _PetAdminCard extends StatelessWidget {
  final Map<String, dynamic> petMap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _PetAdminCard({
    required this.petMap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final name      = petMap['name'] as String? ?? '';
    final species   = petMap['species'] as String? ?? '';
    final breed     = petMap['breed'] as String?;
    final ageMonths = petMap['age_months'] as int?;
    final imageUrl  = petMap['image_url'] as String?;
    final isAdopted = petMap['is_adopted'] as bool? ?? false;
    final shelterName =
        (petMap['shelters'] as Map?)?['name'] as String? ?? 'Refugio desconocido';

    String ageLabel = 'Edad desconocida';
    if (ageMonths != null) {
      ageLabel = ageMonths < 12
          ? '$ageMonths ${ageMonths == 1 ? "mes" : "meses"}'
          : '${ageMonths ~/ 12} ${(ageMonths ~/ 12) == 1 ? "año" : "años"}';
    }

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
          // Imagen
          ClipRRect(
            borderRadius:
                const BorderRadius.horizontal(left: Radius.circular(14)),
            child: SizedBox(
              width: 90,
              height: 90,
              child: RemoteImage(
                url: imageUrl,
                width: 90,
                height: 90,
                placeholderIconSize: 30,
              ),
            ),
          ),

          // Info
          Expanded(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(name,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14),
                            overflow: TextOverflow.ellipsis),
                      ),
                      if (isAdopted)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: context.c.ink.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('Adoptado',
                              style: TextStyle(
                                  color: context.c.ink,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(breed ?? species,
                      style: TextStyle(
                          color: context.c.textSub, fontSize: 12)),
                  Text(ageLabel,
                      style: TextStyle(
                          color: context.c.textSub, fontSize: 12)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.home_work_outlined,
                          size: 11, color: context.c.textSub),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(shelterName,
                            style: TextStyle(
                                color: context.c.textSub, fontSize: 11),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Acciones
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(Icons.edit_outlined,
                    color: context.c.primary, size: 20),
                tooltip: 'Editar',
                onPressed: onEdit,
              ),
              IconButton(
                icon: Icon(Icons.delete_outline,
                    color: context.c.danger, size: 20),
                tooltip: 'Eliminar',
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Stat card

// Botón de selección (especie/género)

