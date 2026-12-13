import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/theme.dart';
import '../../services/supabase_service.dart';
import '../../services/support_service.dart';
import '../../widgets/account_actions.dart';
import '../../widgets/soft_ui.dart';

/// "Ayuda y soporte": answers to common questions, a message form that
/// reaches the Promofy team (admin panel), and the support email.
class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  static const _topics = <String, String>{
    'cupon': 'Cupones',
    'cuenta': 'Mi cuenta',
    'negocio': 'Mi negocio',
    'pago': 'Pagos y planes',
    'privacidad': 'Privacidad y datos',
    'error': 'Algo no funciona',
    'otro': 'Otro',
  };

  static const _faq = <(String, String)>[
    (
      '¿Cómo uso un cupón?',
      'Abre la oferta, toca «¡Quiero mi cupón!» y muestra el código o el QR en caja antes de pagar. '
          'El negocio lo valida y la promoción se aplica a tu cuenta.'
    ),
    (
      '¿Mis cupones funcionan sin internet?',
      'Sí. Los cupones que obtienes se guardan en la pestaña Cupones y puedes mostrarlos sin conexión. '
          'También puedes guardarlos como imagen o PDF.'
    ),
    (
      '¿Por qué no veo ofertas cerca?',
      'Promofy usa tu ubicación solo mientras la app está abierta para mostrarte ofertas cercanas. '
          'Revisa que la ubicación esté activada para Promofy y que tus intereses incluyan las categorías que buscas.'
    ),
    (
      '¿Cómo dejo de recibir notificaciones?',
      'En los ajustes del teléfono, entra a Promofy y desactiva las notificaciones. '
          'También puedes cambiar tus intereses en Mi cuenta.'
    ),
    (
      'Tengo un negocio, ¿cómo publico ofertas?',
      'Crea una cuenta de negocio, completa el perfil de tu local y publica tu primera promoción. '
          'El plan Local es gratis y llega a personas a 2 km.'
    ),
    (
      '¿Hasta dónde llegan mis ofertas?',
      'Depende de tu plan: Local llega a 2 km, Zona a 5 km, Ciudad a toda tu ciudad y Estado a todo tu estado. '
          'Lo ves en Mi negocio → Tu plan.'
    ),
    (
      '¿Cómo elimino mi cuenta y mis datos?',
      'En Mi cuenta, toca «Eliminar cuenta». Borramos tu perfil, tus cupones y tus datos de ubicación. '
          'También puedes pedirlo desde la página web de eliminación de cuenta.'
    ),
    (
      'Vi una promoción engañosa u ofensiva',
      'Abre la oferta, toca la tarjeta para ver los detalles y elige «Reportar esta promoción». '
          'Nuestro equipo la revisa y puede pausarla.'
    ),
  ];

  String _topic = 'cupon';
  final _message = TextEditingController();
  late final TextEditingController _email =
      TextEditingController(text: SupabaseService.auth.currentUser?.email ?? '');
  bool _sending = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_message.text.trim().length < 5) {
      setState(() => _error = 'Cuéntanos un poco más (mínimo 5 caracteres).');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await SupportService.sendMessage(topic: _topic, message: _message.text, replyEmail: _email.text);
      if (!mounted) return;
      setState(() {
        _sent = true;
        _message.clear();
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _mail() async {
    final uri = Uri(scheme: 'mailto', path: supportEmail, queryParameters: {'subject': 'Ayuda con Promofy'});
    final ok = await launchUrl(uri);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Escríbenos a $supportEmail', style: TextStyle(fontFamily: 'Jakarta')),
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = SupabaseService.currentUserId != null;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('Ayuda y soporte')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          const Text('Preguntas frecuentes', style: Soft.section),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(border: Border.all(color: Soft.line), borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                for (var i = 0; i < _faq.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: Soft.line),
                  Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      shape: const Border(),
                      collapsedShape: const Border(),
                      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      expandedAlignment: Alignment.centerLeft,
                      iconColor: Soft.ink,
                      collapsedIconColor: AppTheme.textSecondary,
                      title: Text(_faq[i].$1,
                          style: const TextStyle(
                              fontFamily: 'Jakarta', fontSize: 14.5, fontWeight: FontWeight.w600, color: Soft.ink)),
                      children: [
                        Text(_faq[i].$2,
                            style: const TextStyle(
                                fontFamily: 'Jakarta', fontSize: 13.5, height: 1.5, color: Color(0xFF4A4F5C))),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text('Escríbenos', style: Soft.section),
          const SizedBox(height: 4),
          const Text('Te respondemos por correo, normalmente en menos de 48 horas.',
              style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary)),
          const SizedBox(height: 14),
          if (_sent)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFFEAF7EF), borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: Color(0xFF1F9D55)),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('¡Mensaje enviado! Te contestamos al correo que nos diste.',
                        style: TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: Soft.ink)),
                  ),
                  TextButton(onPressed: () => setState(() => _sent = false), child: const Text('Otro')),
                ],
              ),
            )
          else if (!signedIn)
            const Text('Inicia sesión para enviarnos un mensaje, o escríbenos por correo.',
                style: TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: Soft.ink))
          else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in _topics.entries)
                  ChoiceChip(
                    label: Text(t.value),
                    selected: _topic == t.key,
                    onSelected: (_) => setState(() => _topic = t.key),
                    showCheckmark: false,
                    selectedColor: Soft.ink,
                    labelStyle: TextStyle(
                        fontFamily: 'Jakarta',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _topic == t.key ? Colors.white : Soft.ink),
                    backgroundColor: Soft.grey,
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _message,
              maxLines: 5,
              maxLength: 4000,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: '¿En qué te echamos la mano?'),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Correo para responderte'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_error!, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: Color(0xFFD64545))),
              ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _sending ? null : _send,
                child: _sending
                    ? const SizedBox(
                        width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                    : const Text('Enviar mensaje'),
              ),
            ),
          ],
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _mail,
            icon: const Icon(Icons.mail_outline_rounded, size: 18),
            label: const Text(supportEmail),
          ),
          const SizedBox(height: 28),
          const Text('Legal', style: Soft.section),
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            children: [
              TextButton(onPressed: () => openLegal(context, 'privacidad'), child: const Text('Aviso de privacidad')),
              TextButton(onPressed: () => openLegal(context, 'terminos'), child: const Text('Términos')),
              TextButton(onPressed: () => openLegal(context, 'eliminar-cuenta'), child: const Text('Eliminar mis datos')),
            ],
          ),
        ],
      ),
    );
  }
}
