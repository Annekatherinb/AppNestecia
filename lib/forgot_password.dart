import 'l10n/app_localizations.dart';
// lib/forgot_password.dart
import 'package:flutter/material.dart';
import 'services/api_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _tokenCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();

  bool _loading = false;
  bool _tokenSent = false;
  String? _passwordError;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _tokenCtrl.dispose();
    _newPassCtrl.dispose();
    super.dispose();
  }

  // ─── PASO 1: pedir token ──────────────────────────────────────
  Future<void> _requestToken() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.enterRegistered)),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      await ApiService().forgotPassword(email);
      setState(() => _tokenSent = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF1E3A5F),
            duration: Duration(seconds: 6),
            content: Text(
              "Si el correo se encuentra registrado, se enviaron instrucciones con el token de recuperación.",
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _validatePassword(String password) {
    if (password.length < 12) {
      setState(() => _passwordError = "La contraseña debe tener al menos 12 caracteres.");
      return false;
    }
    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      setState(() => _passwordError = "Debe incluir al menos una letra mayúscula.");
      return false;
    }
    if (!RegExp(r'[a-z]').hasMatch(password)) {
      setState(() => _passwordError = "Debe incluir al menos una letra minúscula.");
      return false;
    }
    if (!RegExp(r'[0-9]').hasMatch(password)) {
      setState(() => _passwordError = "Debe incluir al menos un número.");
      return false;
    }
    setState(() => _passwordError = null);
    return true;
  }

  // ─── PASO 2: resetear contraseña ──────────────────────────────
  Future<void> _resetPassword() async {
    final token = _tokenCtrl.text.trim();
    final newPassword = _newPassCtrl.text;

    if (token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.enterToken)),
      );
      return;
    }

    if (!_validatePassword(newPassword)) {
      return;
    }

    setState(() => _loading = true);
    try {
      await ApiService().resetPassword(token, newPassword);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.green,
          content: Text("✅ Contraseña restablecida exitosamente. Inicia sesión."),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const azul = Color(0xFF00205B);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.resetPage),
        backgroundColor: azul,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_tokenSent) ...[
              Text(
                AppLocalizations.of(context)!.resetIntro,
                style: TextStyle(fontSize: 15, height: 1.4),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context)!.email,
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loading ? null : _requestToken,
                style: ElevatedButton.styleFrom(
                  backgroundColor: azul,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : Text(AppLocalizations.of(context)!.requestToken),
              ),
            ] else ...[
              Text(
                AppLocalizations.of(context)!.resetNext,
                style: TextStyle(fontSize: 15, height: 1.4),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _tokenCtrl,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context)!.resetToken,
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.vpn_key_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _newPassCtrl,
                obscureText: true,
                onChanged: _validatePassword,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context)!.newPassword,
                  errorText: _passwordError,
                  helperText: AppLocalizations.of(context)!.passwordPolicy,
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.lock_outline),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loading ? null : _resetPassword,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : Text(AppLocalizations.of(context)!.resetPassword),
              ),
              TextButton(
                onPressed: () => setState(() => _tokenSent = false),
                child: Text(AppLocalizations.of(context)!.requestAgain),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
