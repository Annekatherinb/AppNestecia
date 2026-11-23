import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'services/api_service.dart';

class StudentRegistrationScreen extends StatefulWidget {
  const StudentRegistrationScreen({super.key});

  @override
  State<StudentRegistrationScreen> createState() =>
      _StudentRegistrationScreenState();
}

class _StudentRegistrationScreenState
    extends State<StudentRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController nombre      = TextEditingController();
  final TextEditingController apellido    = TextEditingController();
  final TextEditingController codigo      = TextEditingController();
  final TextEditingController semestre    = TextEditingController();
  final TextEditingController correo      = TextEditingController();
  final TextEditingController usuario     = TextEditingController();
  final TextEditingController contrasena   = TextEditingController();

  bool _hidePassword = true;
  bool _loading = false;

  @override
  void dispose() {
    nombre.dispose();
    apellido.dispose();
    codigo.dispose();
    semestre.dispose();
    correo.dispose();
    usuario.dispose();
    contrasena.dispose();
    super.dispose();
  }

  // ─── VALIDAR POLÍTICA DE CONTRASEÑA (VULN-05) ─────────────────
  String? _validarContrasena(String? v) {
    final val = (v ?? "").trim();
    if (val.length < 12) {
      return "La contraseña debe tener al menos 12 caracteres.";
    }
    if (!RegExp(r"[A-Z]").hasMatch(val)) {
      return "Debe contener al menos una letra mayúscula.";
    }
    if (!RegExp(r"[a-z]").hasMatch(val)) {
      return "Debe contener al menos una letra minúscula.";
    }
    if (!RegExp(r"\d").hasMatch(val)) {
      return "Debe contener al menos un número.";
    }
    return null;
  }

  // ─── REGISTRO EN BACKEND (F1) ────────────────────────────────
  Future<void> _registrarEstudiante() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      await ApiService().register(
        username: usuario.text.trim().toLowerCase(),
        password: contrasena.text.trim(),
        email:    correo.text.trim(),
        nombre:   nombre.text.trim(),
        apellido: apellido.text.trim(),
        codigo:   codigo.text.trim().isEmpty ? null : codigo.text.trim(),
        semestre: int.tryParse(semestre.text.trim()) ?? 1,
      );

      if (!mounted) return;

      // Diálogo de activación por correo
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) {
          final tokenCtrl = TextEditingController();
          bool verifying = false;

          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                title: const Row(
                  children: [
                    Icon(Icons.mark_email_read_outlined, color: Color(0xFF00205B)),
                    SizedBox(width: 8),
                    Text("Revisa tu correo"),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Hemos registrado tu cuenta. Revisa tu correo (${correo.text.trim()}) para activar tu cuenta.",
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: tokenCtrl,
                      decoration: const InputDecoration(
                        labelText: "Código / Token de verificación",
                        border: OutlineInputBorder(),
                        hintText: "Pega el código aquí",
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: verifying
                        ? null
                        : () => Navigator.pop(ctx),
                    child: const Text("Lo haré después"),
                  ),
                  ElevatedButton(
                    onPressed: verifying
                        ? null
                        : () async {
                            final tok = tokenCtrl.text.trim();
                            if (tok.isEmpty) return;
                            setDialogState(() => verifying = true);
                            try {
                              await ApiService().verifyEmail(tok);
                              if (!context.mounted) return;
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("✅ Cuenta activada exitosamente. Ya puedes iniciar sesión."),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            } catch (e) {
                              if (context.mounted) showApiError(context, e);
                            } finally {
                              setDialogState(() => verifying = false);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00205B),
                      foregroundColor: Colors.white,
                    ),
                    child: verifying
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text("Activar cuenta"),
                  ),
                ],
              );
            },
          );
        },
      );

      if (!mounted) return;
      Navigator.pop(context); // Vuelve al login
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ─── BUILD ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    const azul = Color(0xFF00205B);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Registro de Estudiante",
            style: TextStyle(color: Colors.white)),
        backgroundColor: azul,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            children: [
              _input(
                "Nombre",
                nombre,
                textCapitalization: TextCapitalization.words,
                validator: (v) {
                  if ((v ?? "").trim().isEmpty) return "Campo obligatorio";
                  return null;
                },
              ),
              _input(
                "Apellido",
                apellido,
                textCapitalization: TextCapitalization.words,
                validator: (v) {
                  if ((v ?? "").trim().isEmpty) return "Campo obligatorio";
                  return null;
                },
              ),
              _input(
                "Código de estudiante (opcional)",
                codigo,
                type: TextInputType.number,
                maxLength: 10,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              _input(
                "Semestre",
                semestre,
                type: TextInputType.number,
                maxLength: 2,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) {
                  if ((v ?? "").trim().isEmpty) return null;
                  final n = int.tryParse(v!.trim());
                  if (n == null || n < 1 || n > 16) return "Semestre inválido";
                  return null;
                },
              ),
              _input(
                "Correo electrónico",
                correo,
                type: TextInputType.emailAddress,
                validator: (v) {
                  final ok = RegExp(r"^[^\s@]+@[^\s@]+\.[^\s@]{2,}$")
                      .hasMatch((v ?? "").trim());
                  if (!ok) return "Correo inválido";
                  return null;
                },
              ),
              _input(
                "Usuario",
                usuario,
                validator: (v) {
                  if ((v ?? "").trim().length < 4) return "Mínimo 4 caracteres";
                  return null;
                },
              ),
              _passwordInput(),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loading ? null : _registrarEstudiante,
                style: ElevatedButton.styleFrom(
                  backgroundColor: azul,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: _loading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : const Text("Registrar"),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  "¿Ya tienes cuenta? Volver al inicio de sesión",
                  style: TextStyle(
                    color: azul,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _passwordInput() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: contrasena,
        obscureText: _hidePassword,
        validator: _validarContrasena,
        decoration: InputDecoration(
          labelText: "Contraseña",
          helperText: "Mínimo 12 caracteres, con mayúscula, minúscula y número",
          border: const OutlineInputBorder(),
          suffixIcon: IconButton(
            onPressed: () =>
                setState(() => _hidePassword = !_hidePassword),
            icon: Icon(
                _hidePassword ? Icons.visibility : Icons.visibility_off),
          ),
        ),
      ),
    );
  }

  Widget _input(
    String label,
    TextEditingController controller, {
    TextInputType type = TextInputType.text,
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization textCapitalization = TextCapitalization.none,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        maxLength: maxLength,
        inputFormatters: inputFormatters,
        textCapitalization: textCapitalization,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          counterText: "",
        ),
      ),
    );
  }
}
