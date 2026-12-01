import 'l10n/app_localizations.dart';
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
      setState(() => _message = AppLocalizations.of(context)!.verifyHint);
      return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (resend) {
        await ApiService().resendVerification(email);
        if (mounted) setState(() => _message = AppLocalizations.of(context)!.genericResend);
      } else {
        await ApiService().verifyEmail(email, code);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.verified)),
        );
        Navigator.pop(context);
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _message = localizedError(context,error));
    } catch (_) {
      if (mounted) setState(() => _message = AppLocalizations.of(context)!.connectionFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(AppLocalizations.of(context)!.verifyTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.email == null)
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: AppLocalizations.of(context)!.email),
            ),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 6,
            decoration: InputDecoration(labelText: AppLocalizations.of(context)!.code),
          ),
          if (_message != null) Text(_message!),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(AppLocalizations.of(context)!.later),
        ),
        TextButton(
          onPressed: _busy ? null : () => _submit(resend: true),
          child: Text(AppLocalizations.of(context)!.resend),
        ),
        ElevatedButton(
          onPressed: _busy ? null : () => _submit(resend: false),
          child: Text(AppLocalizations.of(context)!.activate),
        ),
      ],
    );
  }
}
