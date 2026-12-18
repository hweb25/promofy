import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/theme.dart';
import '../services/auth_service.dart';
import 'package:promofy/config/i18n.dart';

/// "¿Olvidaste tu contraseña?" sheet.
///
/// Step 1 asks for the email and sends the reset email (it has a button for
/// the web and a 6-digit code). Step 2 takes that code and the new password,
/// and leaves the person signed in. Returns true when the password changed.
Future<bool> showForgotPasswordSheet(BuildContext context, {String email = ''}) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _ForgotPasswordSheet(email: email),
  );
  return ok == true;
}

class _ForgotPasswordSheet extends StatefulWidget {
  final String email;
  const _ForgotPasswordSheet({required this.email});

  @override
  State<_ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends State<_ForgotPasswordSheet> {
  static const _min = 8;
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeStep = false;
  bool _busy = false;
  bool _hide = true;
  String? _error;
  String? _note;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _emailOk => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim());
  bool get _ready => _code.text.length >= 6 && _password.text.length >= _min;

  Future<void> _send() async {
    if (!_emailOk || _busy) {
      if (!_emailOk) setState(() => _error = tr('Escribe el correo con el que te registraste.'));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _note = null;
    });
    try {
      await AuthService().sendPasswordReset(_email.text);
      _codeStep = true;
      _code.clear();
    } catch (e) {
      _error = authErrorEs(e);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_password.text.length < _min) {
      setState(() => _error = tr('La contraseña necesita al menos {0} caracteres.', [_min]));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _note = null;
    });
    try {
      await AuthService().resetPasswordWithCode(email: _email.text, code: _code.text, password: _password.text);
      if (mounted) Navigator.of(context).pop(true);
      return;
    } catch (e) {
      _error = authErrorEs(e);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _resend() async {
    setState(() {
      _busy = true;
      _error = null;
      _note = null;
    });
    try {
      await AuthService().sendPasswordReset(_email.text);
      _code.clear();
      _note = tr('Listo, te mandamos otro correo con un código nuevo.');
    } catch (e) {
      _error = authErrorEs(e);
    }
    if (mounted) setState(() => _busy = false);
  }

  InputDecoration _field(String hint, {Widget? suffix}) => InputDecoration(
        hintText: hint,
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0xFFF3F5F9),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.accentDeep, width: 1.5),
        ),
      );

  @override
  Widget build(BuildContext context) {
    const body = TextStyle(fontFamily: 'Jakarta', fontSize: 14, height: 1.5, color: AppTheme.textSecondary);
    const strong = TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary);
    const codeStyle = TextStyle(
      fontFamily: 'Jakarta',
      fontSize: 28,
      fontWeight: FontWeight.w700,
      letterSpacing: 10,
      color: AppTheme.accentDeep,
    );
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
                child: Icon(_codeStep ? Icons.mark_email_unread_rounded : Icons.key_rounded,
                    size: 34, color: AppTheme.accentDeep),
              ),
              const SizedBox(height: 18),
              Text(
                _codeStep ? tr('Nueva contraseña') : tr('¿Olvidaste tu contraseña?'),
                style: const TextStyle(
                    fontFamily: 'Jakarta', fontSize: 22, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 8),
              if (!_codeStep)
                Text(
                  tr('No pasa nada. Escribe tu correo y te mandamos un código para elegir una nueva.'),
                  textAlign: TextAlign.center,
                  style: body,
                )
              else
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: tr('Te mandamos un correo a ')),
                    TextSpan(text: _email.text.trim(), style: strong),
                    TextSpan(text: tr('. Escribe el código de 6 dígitos y tu contraseña nueva.')),
                  ]),
                  textAlign: TextAlign.center,
                  style: body,
                ),
              const SizedBox(height: 22),
              if (!_codeStep)
                TextField(
                  controller: _email,
                  autofocus: widget.email.isEmpty,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.send,
                  onChanged: (_) => setState(() => _error = null),
                  onSubmitted: (_) => _send(),
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 16),
                  decoration: _field(tr('tu@correo.com')),
                )
              else ...[
                TextField(
                  controller: _code,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 8,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() => _error = null),
                  style: codeStyle,
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '000000',
                    hintStyle: codeStyle.copyWith(color: AppTheme.accentDeep.withValues(alpha: 0.18)),
                    filled: true,
                    fillColor: AppTheme.accentSoft.withValues(alpha: 0.6),
                    contentPadding: const EdgeInsets.symmetric(vertical: 18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: AppTheme.accentDeep, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  obscureText: _hide,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() => _error = null),
                  onSubmitted: (_) => _ready ? _save() : null,
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 16),
                  decoration: _field(
                    tr('Contraseña nueva (mínimo {0})', [_min]),
                    suffix: IconButton(
                      tooltip: _hide ? tr('Mostrar contraseña') : tr('Ocultar contraseña'),
                      icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          color: AppTheme.textSecondary),
                      onPressed: () => setState(() => _hide = !_hide),
                    ),
                  ),
                ),
              ],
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
                  onPressed: _busy ? null : (_codeStep ? (_ready ? _save : null) : _send),
                  child: _busy
                      ? const SizedBox(
                          width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                      : Text(_codeStep ? tr('Guardar y entrar') : tr('Mandarme el código')),
                ),
              ),
              const SizedBox(height: 4),
              if (_codeStep) ...[
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    TextButton(
                      onPressed: _busy ? null : _resend,
                      child: Text(tr('Mandar otro código'), style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600)),
                    ),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                                _codeStep = false;
                                _error = null;
                                _note = null;
                              }),
                      child: Text(tr('Cambiar correo'),
                          style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                    ),
                  ],
                ),
                Text(
                  tr('¿No llega? Checa spam o promociones.'),
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textLight),
                ),
              ] else
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(tr('Mejor no'),
                      style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
