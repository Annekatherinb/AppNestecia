import 'l10n/app_localizations.dart';
import 'assistant/panel.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'login.dart';
import 'services/api_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _loading = true;
  bool _saving = false;
  bool editando = false;
  double _editBtnScale = 1.0;

  final TextEditingController _nombreCtrl = TextEditingController();
  final TextEditingController _apellidoCtrl = TextEditingController();
  final TextEditingController _correoCtrl = TextEditingController();

  Map<String, dynamic>? _user;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _apellidoCtrl.dispose();
    _correoCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUserProfile() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService().getProfile();
      setState(() {
        _user = data;
        _nombreCtrl.text = data['nombre'] ?? '';
        _apellidoCtrl.text = data['apellido'] ?? '';
        _correoCtrl.text = data['email'] ?? '';
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        showApiError(context, e);
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _guardarCambios() async {
    setState(() => _saving = true);
    try {
      final updated = await ApiService().updateProfile({
        "nombre": _nombreCtrl.text.trim(),
        "apellido": _apellidoCtrl.text.trim(),
        "email": _correoCtrl.text.trim(),
      });
      setState(() {
        _user = updated;
        editando = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Perfil actualizado correctamente"), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _cerrarSesion() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(AppLocalizations.of(context)!.exitPrompt),
        content: Text(AppLocalizations.of(context)!.exitMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(AppLocalizations.of(context)!.exitYes, style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmado == true) {
      // VULN-07: Logout real y limpieza de almacenamiento seguro y memoria
      await ApiService().logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context)!.profile, style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
          backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final nombre = _user?['nombre'] ?? '';
    final apellido = _user?['apellido'] ?? '';
    final codigo = _user?['codigo'] ?? 'Sin código';
    final correo = _user?['email'] ?? '';
    final especializacion = _user?['especializacion'] ?? 'Anestesiología';
    final semestre = _user?['semestre']?.toString() ?? '1';
    final fechaIngreso = _user?['fecha_ingreso'] ?? (_user?['created_at'] != null ? _user!['created_at'].toString().split('T')[0] : 'No registrada');
    final rol = _user?['rol'] ?? 'estudiante';

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        elevation: 2,
        title: Text(AppLocalizations.of(context)!.profile, style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
        actions: [
          GestureDetector(
            onTapDown: (_) => setState(() => _editBtnScale = 0.9),
            onTapUp: (_) {
              setState(() => _editBtnScale = 1.0);
              if (editando) {
                _guardarCambios();
              } else {
                setState(() => editando = true);
              }
            },
            onTapCancel: () => setState(() => _editBtnScale = 1.0),
            child: AnimatedScale(
              scale: _editBtnScale,
              duration: const Duration(milliseconds: 200),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: CircleAvatar(
                  backgroundColor: editando ? Colors.green[400] : Colors.blueGrey,
                  child: _saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Icon(editando ? Icons.save : Icons.edit, color: Colors.white),
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            tooltip: "Cerrar sesión",
            onPressed: _cerrarSesion,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextButton.icon(onPressed: () => openAssistant(context), icon: const Icon(Icons.help_outline), label: Text(AppLocalizations.of(context)!.instructions)),
            Center(
              child: CircleAvatar(
                radius: 50,
                backgroundColor: const Color(0xFF00205B),
                child: Text(
                  nombre.isNotEmpty ? nombre[0].toUpperCase() : 'U',
                  style: const TextStyle(fontSize: 40, color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "$nombre $apellido",
              style: GoogleFonts.rubik(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            Text(
              "Rol: ${rol.toUpperCase()}",
              style: GoogleFonts.rubik(fontSize: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 4,
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (editando) ...[
                      TextField(
                        controller: _nombreCtrl,
                        decoration: InputDecoration(labelText: AppLocalizations.of(context)!.firstName, border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _apellidoCtrl,
                        decoration: InputDecoration(labelText: AppLocalizations.of(context)!.lastName, border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _correoCtrl,
                        decoration: InputDecoration(labelText: AppLocalizations.of(context)!.email, border: OutlineInputBorder()),
                      ),
                    ] else ...[
                      _infoRow(Icons.person, AppLocalizations.of(context)!.firstName, "$nombre $apellido"),
                      const Divider(),
                      _infoRow(Icons.badge, "Código estudiante", codigo),
                      const Divider(),
                      _infoRow(Icons.email, "Correo", correo),
                      const Divider(),
                      _infoRow(Icons.school, "Especialización", especializacion),
                      const Divider(),
                      _infoRow(Icons.timeline, "Semestre", semestre),
                      const Divider(),
                      _infoRow(Icons.calendar_today, "Fecha de ingreso", fechaIngreso.toString()),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF00205B), size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
