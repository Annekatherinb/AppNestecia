import 'assistant/panel.dart';
// lib/settings_page.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'login.dart';
import 'preferences.dart';
import 'l10n/app_localizations.dart';
import 'profile.dart';
import 'services/api_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool notif = true;
  bool haptics = true;


  Map<String, dynamic>? _user;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  void _loadUser() {
    setState(() {
      _user = ApiService().currentUser;
    });
    // Si no está cargado en caché, refrescar perfil
    if (_user == null) {
      ApiService().getProfile().then((data) {
        if (mounted) setState(() => _user = data);
      }).catchError((_) {});
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.logout),
        content: const Text("¿Estás seguro de que deseas salir de tu cuenta?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Cerrar sesión", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await ApiService().logout();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF00A89D);

    final String fullName = _user != null
        ? "${_user!['nombre'] ?? ''} ${_user!['apellido'] ?? ''}".trim()
        : AppLocalizations.of(context)!.username;
    final String email = _user?['email'] ?? "correo@javerianacali.edu.co";
    final String role = _user?['especializacion'] ?? AppLocalizations.of(context)!.resident;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: primary,
        title: Text(
          AppLocalizations.of(context)!.settings,
          style: GoogleFonts.rubik(fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        children: [
          _ProfileCard(
            name: fullName.isNotEmpty ? fullName : "Residente PUJC",
            role: role,
            email: email,
            onEdit: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfilePage()),
              );
              _loadUser();
            },
          ),
          const SizedBox(height: 14),

          _SectionTitle(AppLocalizations.of(context)!.account),
          _SettingsTile(
            icon: Icons.person_outline,
            title: AppLocalizations.of(context)!.profile,
            subtitle: AppLocalizations.of(context)!.profileDetails,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfilePage()),
              );
              _loadUser();
            },
          ),

          const SizedBox(height: 12),
          _SectionTitle(AppLocalizations.of(context)!.application),

          _SwitchTile(
            icon: Icons.notifications_none,
            title: AppLocalizations.of(context)!.notifications,
            subtitle: AppLocalizations.of(context)!.reminders,
            value: notif,
            onChanged: (v) => setState(() => notif = v),
          ),
          _SwitchTile(
            icon: Icons.vibration,
            title: "Haptics",
            subtitle: AppLocalizations.of(context)!.vibration,
            value: haptics,
            onChanged: (v) => setState(() => haptics = v),
          ),
          const PreferenceControls(),
          const SizedBox(height: 12),
          _SectionTitle(AppLocalizations.of(context)!.support),
          _SettingsTile(
            icon: Icons.help_outline,
            title: AppLocalizations.of(context)!.supportHelp,
            subtitle: AppLocalizations.of(context)!.faq,
            onTap: () => openAssistant(context),
          ),
          _SettingsTile(
            icon: Icons.info_outline,
            title: AppLocalizations.of(context)!.about,
            subtitle: "AppNestecia v2.0 • Pontificia Universidad Javeriana Cali",
            onTap: () {},
          ),

          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            label: Text(AppLocalizations.of(context)!.logout),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
              side: const BorderSide(color: Colors.redAccent),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final String name;
  final String role;
  final String email;
  final VoidCallback onEdit;

  const _ProfileCard({
    required this.name,
    required this.role,
    required this.email,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF00A89D);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: primary.withOpacity(0.15),
            child: const Icon(Icons.person, color: primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: GoogleFonts.rubik(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  role,
                  style: GoogleFonts.rubik(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  style: GoogleFonts.rubik(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Text(
        text,
        style: GoogleFonts.rubik(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: const Color(0xFF00A89D)),
        title: Text(
          title,
          style: GoogleFonts.rubik(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          subtitle,
          style: GoogleFonts.rubik(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        secondary: Icon(icon, color: const Color(0xFF00A89D)),
        title: Text(
          title,
          style: GoogleFonts.rubik(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          subtitle,
          style: GoogleFonts.rubik(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        activeThumbColor: const Color(0xFF00A89D),
      ),
    );
  }
}
