import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/providers/role_provider.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/donation_service.dart';
import '../../../data/services/meeting_service.dart';
import '../../../data/services/role_service.dart';
import '../../widgets/common.dart';
import '../../widgets/logout.dart';

// Stats provider
final _profileStatsProvider =
    FutureProvider.autoDispose<Map<String, int>>((_) async {
  final results = await Future.wait([
    MeetingService().getMyMeetings(),
    DonationService().getMyDonations(),
  ]);
  return {
    'meetings':  results[0].length,
    'donations': results[1].length,
  };
});

// Screen
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameCtrl  = TextEditingController();
  bool _editingName = false;
  bool _savingName  = false;
  bool _uploadingAvatar = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  // Avatar
  Future<void> _pickAndUploadAvatar() async {
    final picker = ImagePicker();
    final file   = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (file == null) return;

    setState(() => _uploadingAvatar = true);
    try {
      final bytes = await file.readAsBytes();
      final ext   = file.name.split('.').last.toLowerCase();
      final url   = await RoleService().uploadAvatar(bytes, ext);

      final profile = ref.read(roleProvider).valueOrNull;
      if (profile == null) return;

      await RoleService().updateProfile(
        fullName:  profile.fullName ?? '',
        avatarUrl: url,
      );
      await ref.read(roleProvider.notifier).reload();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto actualizada')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  // Nombre
  void _startEditName(String current) {
    _nameCtrl.text = current;
    setState(() => _editingName = true);
  }

  Future<void> _saveName() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;

    setState(() => _savingName = true);
    try {
      await RoleService().updateProfile(fullName: name);
      await ref.read(roleProvider.notifier).reload();
      setState(() => _editingName = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nombre actualizado')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _savingName = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final roleAsync = ref.watch(roleProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: R.constrain(
        roleAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error:   (e, _) => Center(child: Text('Error: $e')),
          data:    (profile) {
            if (profile == null) {
              return const Center(child: Text('Perfil no encontrado'));
            }
            return _buildBody(profile);
          },
        ),
        maxWidth: R.maxForm,
      ),
    );
  }

  Widget _buildBody(UserProfile profile) {
    final email    = AuthService().currentEmail ?? '';
    final fmtDate  = DateFormat('d MMM yyyy', 'es');
    final rolColor = _roleColor(profile.role);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Avatar
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              _AvatarWidget(
                avatarUrl: profile.avatarUrl,
                uploading: _uploadingAvatar,
              ),
              Material(
                color: context.c.primary,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: _uploadingAvatar ? null : _pickAndUploadAvatar,
                  customBorder: const CircleBorder(),
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.camera_alt, color: Colors.white, size: 16),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Nombre
          _editingName
              ? Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nameCtrl,
                        autofocus: true,
                        decoration: const InputDecoration(
                          labelText: 'Nombre',
                        ),
                        onSubmitted: (_) => _saveName(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => setState(() => _editingName = false),
                      icon: const Icon(Icons.close),
                    ),
                    _savingName
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : IconButton(
                            onPressed: _saveName,
                            icon: Icon(Icons.check,
                                color: context.c.success),
                          ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      profile.fullName?.isNotEmpty == true
                          ? profile.fullName!
                          : 'Sin nombre',
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      icon: Icon(Icons.edit_outlined,
                          size: 18, color: context.c.textSub),
                      onPressed: () =>
                          _startEditName(profile.fullName ?? ''),
                    ),
                  ],
                ),

          const SizedBox(height: 4),

          // Email
          Text(email,
              style:
                  TextStyle(color: context.c.textSub, fontSize: 14)),

          const SizedBox(height: 10),

          // Badge rol
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: rolColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _roleLabel(profile.role),
              style: TextStyle(
                color: rolColor,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),

          const SizedBox(height: 6),

          // Miembro desde
          Text(
            'Miembro desde ${fmtDate.format(profile.createdAt)}',
            style:
                TextStyle(color: context.c.textSub, fontSize: 12),
          ),

          const SizedBox(height: 28),

          // Estadísticas
          Consumer(
            builder: (_, ref, _) {
              final statsAsync = ref.watch(_profileStatsProvider);
              return statsAsync.when(
                loading: () => const SizedBox(
                  height: 80,
                  child:
                      Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => const SizedBox(),
                data: (stats) => IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: StatCard(
                          icon: Icons.event_available_outlined,
                          label: 'Citas',
                          value: '${stats['meetings']}',
                          color: context.c.ink,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          icon: Icons.volunteer_activism_outlined,
                          label: 'Donaciones',
                          value: '${stats['donations']}',
                          color: context.c.success,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 28),

          // Accesos rápidos
          if (profile.isShelter || profile.isAdmin)
            _QuickLink(
              icon: Icons.home_work_outlined,
              label: 'Editar mi refugio',
              onTap: () => context.push('/shelter-settings'),
            ),
          _QuickLink(
            icon: Icons.event_outlined,
            label: 'Mis citas',
            onTap: () => context.push('/meetings'),
          ),
          _QuickLink(
            icon: Icons.volunteer_activism_outlined,
            label: 'Mis donaciones',
            onTap: () => context.push('/my-donations'),
          ),

          const SizedBox(height: 12),
          const _ThemeSwitch(),

          const SizedBox(height: 32),

          // Cerrar sesión
          OutlinedButton.icon(
            onPressed: () => cerrarSesion(context, ref),
            icon: Icon(Icons.logout, color: context.c.danger),
            label: Text('Cerrar sesión',
                style: TextStyle(color: context.c.danger)),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              side: BorderSide(color: context.c.danger),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
    );
  }

  Color _roleColor(String role) => switch (role) {
        'admin'   => context.c.ink,
        'refugio' => context.c.primary,
        _         => context.c.textSub,
      };

  String _roleLabel(String role) => switch (role) {
        'admin'   => 'Administrador',
        'refugio' => 'Refugio',
        _         => 'Adoptante',
      };
}

// Avatar widget
class _AvatarWidget extends StatelessWidget {
  final String? avatarUrl;
  final bool uploading;
  const _AvatarWidget({this.avatarUrl, required this.uploading});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      height: 110,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: context.c.primary, width: 3),
      ),
      child: ClipOval(
        child: uploading
            ? ColoredBox(
                color: context.c.surface,
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : RemoteImage(
                url: avatarUrl,
                placeholderIcon: Icons.person,
                placeholderIconSize: 50,
              ),
      ),
    );
  }
}

/// Selector de tema: claro, oscuro o el del sistema.
class _ThemeSwitch extends ConsumerWidget {
  const _ThemeSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modo = ref.watch(themeModeProvider);
    final oscuro = modo == ThemeMode.dark ||
        (modo == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: oscuro,
          onChanged: (_) => ref
              .read(themeModeProvider.notifier)
              .toggle(oscuro ? Brightness.dark : Brightness.light),
          secondary: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: context.c.surface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(oscuro ? Icons.dark_mode : Icons.light_mode,
                color: context.c.primary),
          ),
          title: const Text('Modo oscuro',
              style: TextStyle(fontWeight: FontWeight.w500)),
          subtitle: modo == ThemeMode.system
              ? Text('Siguiendo al sistema',
                  style: TextStyle(color: context.c.textSub, fontSize: 12))
              : null,
        ),
        if (modo != ThemeMode.system)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () =>
                  ref.read(themeModeProvider.notifier).set(ThemeMode.system),
              child: const Text('Usar el del sistema'),
            ),
          ),
      ],
    );
  }
}

class _QuickLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickLink(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: context.c.surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: context.c.primary),
      ),
      title: Text(label,
          style: const TextStyle(fontWeight: FontWeight.w500)),
      trailing: Icon(Icons.arrow_forward_ios,
          size: 14, color: context.c.textSub),
      onTap: onTap,
    );
  }
}
