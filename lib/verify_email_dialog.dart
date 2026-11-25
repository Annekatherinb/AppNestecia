import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'services/api_service.dart';

class VerifyEmailDialog extends StatefulWidget {
  const VerifyEmailDialog({super.key, this.email});

  final String? email;

  @override
  State<VerifyEmailDialog> createState() => _VerifyEmailDialogState();
}

class _VerifyEmailDialogState extends State<VerifyEmailDialog> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool resend}) async {
    final email = widget.email ?? _email.text.trim();
    final code = _code.text;
    if (!email.contains('@') || (!resend && code.length != 6)) {
      setState(() => _message = 'Revisa el correo y el código de seis dígitos.');
      return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (resend) {
        final response = await ApiService().resendVerification(email);
        if (mounted) setState(() => _message = response['message'] as String);
      } else {
        await ApiService().verifyEmail(email, code);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Correo verificado. Ya puedes iniciar sesión.')),
        );
        Navigator.pop(context);
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _message = error.message);
    } catch (_) {
      if (mounted) setState(() => _message = 'No se pudo conectar. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Verifica tu correo'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.email == null)
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Correo electrónico'),
            ),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 6,
            decoration: const InputDecoration(labelText: 'Código de verificación'),
          ),
          if (_message != null) Text(_message!),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Lo haré después'),
        ),
        TextButton(
          onPressed: _busy ? null : () => _submit(resend: true),
          child: const Text('Reenviar código'),
        ),
        ElevatedButton(
          onPressed: _busy ? null : () => _submit(resend: false),
          child: const Text('Activar cuenta'),
        ),
      ],
    );
  }
}
