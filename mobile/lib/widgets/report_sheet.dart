import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/promotion.dart';
import '../services/support_service.dart';
import 'soft_ui.dart';

/// "Reportar esta promoción": pick a reason, add details, send. The Promofy
/// team sees it in the admin panel and can pause the promotion.
Future<void> showReportSheet(BuildContext context, Promotion promo) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _ReportSheet(promo: promo),
  );
}

class _ReportSheet extends StatefulWidget {
  final Promotion promo;
  const _ReportSheet({required this.promo});

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  static const _reasons = <String, String>{
    'enganosa': 'Engañosa o falsa (precio, oferta o condiciones)',
    'ofensiva': 'Ofensiva o inapropiada',
    'ilegal': 'Ilegal o peligrosa',
    'spam': 'Spam o repetida',
    'otro': 'Otro motivo',
  };
  String? _reason;
  final _details = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_reason == null) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await SupportService.reportPromotion(promotionId: widget.promo.id, reason: _reason!, details: _details.text);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Gracias por avisarnos. Vamos a revisar esta promoción.', style: TextStyle(fontFamily: 'Jakarta')),
        behavior: SnackBarBehavior.floating,
      ));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                    width: 40, height: 4, decoration: BoxDecoration(color: Soft.line, borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 16),
              const Text('Reportar promoción',
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w700, color: Soft.ink)),
              const SizedBox(height: 4),
              Text('“${widget.promo.title}” · ${widget.promo.businessName ?? ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary)),
              const SizedBox(height: 14),
              for (final e in _reasons.entries)
                InkWell(
                  onTap: () => setState(() => _reason = e.key),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Icon(
                          _reason == e.key ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                          size: 22,
                          color: _reason == e.key ? AppTheme.primaryColor : AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(e.value,
                              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: Soft.ink)),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              TextField(
                controller: _details,
                maxLines: 3,
                maxLength: 2000,
                decoration: const InputDecoration(hintText: 'Cuéntanos qué pasó (opcional)'),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: Color(0xFFD64545))),
                ),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _reason == null || _sending ? null : _send,
                  child: _sending
                      ? const SizedBox(
                          width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                      : const Text('Enviar reporte'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
