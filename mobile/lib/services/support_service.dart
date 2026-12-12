import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

/// Email people can always write to (also shown on the landing site).
const supportEmail = 'soporte@youssefelkarmi.tech';

/// App version sent with support messages (keep in step with pubspec.yaml).
const appVersion = '1.0.0';

/// "Ayuda y soporte" messages and reports on promotions (migration 013).
class SupportService {
  static String get _platform => kIsWeb ? 'web' : (Platform.isIOS ? 'ios' : (Platform.isAndroid ? 'android' : 'other'));

  /// Topics: cuenta, cupon, negocio, pago, privacidad, error, otro.
  static Future<void> sendMessage({required String topic, required String message, String? replyEmail}) async {
    if (SupabaseService.currentUserId == null) throw const SupportException('Inicia sesión para escribirnos');
    try {
      await SupabaseService.client.from('support_tickets').insert({
        'topic': topic,
        'message': message.trim(),
        if (replyEmail != null && replyEmail.trim().isNotEmpty) 'email': replyEmail.trim(),
        'platform': _platform,
        'app_version': appVersion,
      });
    } on PostgrestException catch (e) {
      throw SupportException(e.code == '54000' ? e.message : 'No se pudo enviar. Revisa tu conexión e inténtalo de nuevo.');
    }
  }

  /// Reasons: enganosa, ofensiva, ilegal, spam, otro.
  static Future<void> reportPromotion({required String promotionId, required String reason, String? details}) async {
    if (SupabaseService.currentUserId == null) throw const SupportException('Inicia sesión para reportar');
    try {
      await SupabaseService.client.from('content_reports').insert({
        'promotion_id': promotionId,
        'reason': reason,
        if (details != null && details.trim().isNotEmpty) 'details': details.trim(),
      });
    } on PostgrestException catch (e) {
      if (e.code == '23505') throw const SupportException('Ya reportaste esta promoción. La estamos revisando.');
      throw SupportException(e.code == '54000' ? e.message : 'No se pudo enviar el reporte. Inténtalo de nuevo.');
    }
  }
}

class SupportException implements Exception {
  final String message;
  const SupportException(this.message);
  @override
  String toString() => message;
}
