import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/theme.dart';
import '../services/auth_service.dart';
import 'package:promofy/config/i18n.dart';

/// "Confirma tu correo" sheet, shown after sign-up when the account still has
/// to be confirmed, or when signing in to an unconfirmed account.
///
/// The email from Promofy has a button and a 6-digit code. Typing the code
/// here confirms the account and signs in straight away. Returns true when
/// that happened.
Future<bool> showConfirmEmailSheet(BuildContext context, {required String email}) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _ConfirmEmailSheet(email: email),
  );
  return ok == true;
}

class _ConfirmEmailSheet extends StatefulWidget {
  final String email;
  const _ConfirmEmailSheet({required this.email});

  @override
  State<_ConfirmEmailSheet> createState() => _ConfirmEmailSheetState();
}

class _ConfirmEmailSheetState extends State<_ConfirmEmailSheet> {
  final _code = TextEditingController();
  bool _sending = false;
  bool _verifying = false;
  String? _note;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  bool get _codeReady => _code.text.length >= 6;

  Future<void> _verify() async {
    if (!_codeReady || _verifying) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _verifying = true;
      _error = null;
      _note = null;
    });
    try {
      await AuthService().verifySignupCode(email: widget.email, code: _code.text);
      if (mounted) Navigator.of(context).pop(true);
      return;
    } catch (e) {
      _error = authErrorEs(e);
    }
    if (mounted) setState(() => _verifying = false);
  }

  Future<void> _resend() async {
    setState(() {
      _sending = true;
      _note = null;
      _error = null;
    });
    try {
      await AuthService().resendConfirmation(widget.email);
      _code.clear();
      _note = tr('Listo, te enviamos otro correo con un código nuevo.');
    } catch (e) {
      _error = authErrorEs(e);
    }
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    const body = TextStyle(fontFamily: 'Jakarta', fontSize: 14, height: 1.5, color: AppTheme.textSecondary);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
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
                width: 72,
                height: 72,
                decoration: BoxDecoration(color: AppTheme.accentSoft, borderRadius: BorderRadius.circular(24)),
                child: const Icon(Icons.mark_email_unread_rounded, size: 34, color: AppTheme.accentDeep),
              ),
              const SizedBox(height: 18),
              Text(
                tr('Confirma tu correo'),
                style: TextStyle(fontFamily: 'Jakarta', fontSize: 22, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: tr('Te enviamos un correo de Promofy a ')),
                  TextSpan(
                    text: widget.email,
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                  ),
                  TextSpan(text: tr('. Escribe aquí el código de 6 cifras o pulsa el botón del correo.')),
                ]),
                textAlign: TextAlign.center,
                style: body,
              ),
              const SizedBox(height: 22),
              TextField(
                controller: _code,
                autofocus: true,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 8,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() => _error = null),
                onSubmitted: (_) => _verify(),
                style: const TextStyle(
                  fontFamily: 'Jakarta',
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 10,
                  color: AppTheme.accentDeep,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '000000',
                  hintStyle: TextStyle(
                    fontFamily: 'Jakarta',
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 10,
                    color: AppTheme.accentDeep.withOpacity(0.18),
                  ),
                  filled: true,
                  fillColor: AppTheme.accentSoft.withOpacity(0.6),
                  contentPadding: const EdgeInsets.symmetric(vertical: 18),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: _error != null ? AppTheme.errorColor : Colors.transparent, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: _error != null ? AppTheme.errorColor : AppTheme.accentDeep, width: 1.5),
                  ),
                ),
              ),
              if (_error != null || _note != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error ?? _note!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Jakarta',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _error != null ? AppTheme.errorColor : AppTheme.accentDeep,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _codeReady && !_verifying ? _verify : null,
                  child: _verifying
                      ? const SizedBox(
                          width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                      : Text(tr('Confirmar')),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: _sending ? null : _resend,
                    child: Text(_sending ? tr('Enviando…') : tr('Reenviar correo'),
                        style: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600)),
                  ),
                  const Text('·', style: TextStyle(color: AppTheme.textLight)),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(tr('Lo haré luego'),
                        style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                  ),
                ],
              ),
              Text(
                tr('¿No llega? Revisa spam o promociones.'),
                style: TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textLight),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
