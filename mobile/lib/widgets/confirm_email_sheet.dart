import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../services/auth_service.dart';

/// "Check your inbox" sheet shown after sign-up when the account still has
/// to be confirmed by email, or when signing in to an unconfirmed account.
Future<void> showConfirmEmailSheet(BuildContext context, {required String email}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _ConfirmEmailSheet(email: email),
  );
}

class _ConfirmEmailSheet extends StatefulWidget {
  final String email;
  const _ConfirmEmailSheet({required this.email});

  @override
  State<_ConfirmEmailSheet> createState() => _ConfirmEmailSheetState();
}

class _ConfirmEmailSheetState extends State<_ConfirmEmailSheet> {
  bool _sending = false;
  String? _note;

  Future<void> _resend() async {
    setState(() {
      _sending = true;
      _note = null;
    });
    try {
      await AuthService().resendConfirmation(widget.email);
      _note = 'Listo, te enviamos otro correo.';
    } catch (e) {
      _note = authErrorEs(e);
    }
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: const Color(0xFFE1E4EA), borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 24),
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(26),
              ),
              child: const Icon(Icons.mark_email_unread_rounded, size: 38, color: AppTheme.primaryColor),
            ),
            const SizedBox(height: 18),
            const Text(
              'Confirma tu correo',
              style: TextStyle(fontFamily: 'Poppins', fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'Te enviamos un enlace a '),
                TextSpan(
                  text: widget.email,
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                ),
                const TextSpan(text: '. Ábrelo para activar tu cuenta y luego inicia sesión aquí.'),
              ]),
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Poppins', fontSize: 14, height: 1.5, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 6),
            const Text(
              '¿No llega? Revisa la carpeta de spam.',
              style: TextStyle(fontFamily: 'Poppins', fontSize: 12.5, color: AppTheme.textLight),
            ),
            if (_note != null) ...[
              const SizedBox(height: 10),
              Text(_note!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontFamily: 'Poppins', fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.primaryColor)),
            ],
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Entendido'),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: _sending ? null : _resend,
              child: Text(_sending ? 'Enviando…' : 'Reenviar correo',
                  style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}
