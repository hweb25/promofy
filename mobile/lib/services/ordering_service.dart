import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/ordering.dart';
import 'supabase_service.dart';
import 'package:promofy/config/i18n.dart';

/// Result of placing an order or booking: the new id, or the reason it failed.
class PlaceResult {
  final String? id;
  final String? error;
  final bool closed;
  const PlaceResult({this.id, this.error, this.closed = false});
  bool get ok => id != null;
}

/// Pickup / delivery orders and appointments for customers (migration 020).
/// Prices, discounts and free times are always worked out by the database.
class OrderingService {
  static SupabaseClient get _c => SupabaseService.client;

  static String friendly(Object e) {
    final m = e is PostgrestException ? e.message : e.toString();
    if (RegExp(r'Failed host lookup|SocketException|Connection|timed out', caseSensitive: false).hasMatch(m)) {
      return tr('Sin conexión. Revisa tu internet e inténtalo otra vez.');
    }
    if (RegExp(r'quote_order|place_order|book_appointment|appointment_slots|does not exist|schema cache', caseSensitive: false)
        .hasMatch(m)) {
      return tr('Esta función todavía no está disponible.');
    }
    if (m.contains('level_required')) {
      return tr('Esta oferta es exclusiva para clientes de un nivel más alto. Sigue usando Promofy para desbloquearla.');
    }
    return tr('Algo salió mal. Inténtalo otra vez.');
  }

  /// What the business offers; null before the database update.
  static Future<Fulfillment?> fulfillment(String businessId) async {
    try {
      final row = await _c.from('businesses').select(Fulfillment.columns).eq('id', businessId).maybeSingle();
      return row == null ? null : Fulfillment.fromJson(row);
    } catch (_) {
      return null;
    }
  }

  static List<Map<String, dynamic>> _items(Map<String, int> cart) =>
      [for (final e in cart.entries) if (e.value > 0) {'id': e.key, 'qty': e.value}];

  static Future<OrderQuote> quote({
    required String businessId,
    required String mode,
    required Map<String, int> cart,
    String? promotionId,
    double? lat,
    double? lng,
  }) async {
    try {
      final r = await _c.rpc('quote_order', params: {
        'p_business_id': businessId,
        'p_mode': mode,
        'p_items': _items(cart),
        'p_promotion_id': promotionId,
        'p_lat': lat,
        'p_lng': lng,
      });
      return OrderQuote.fromJson(Map<String, dynamic>.from(r as Map));
    } catch (e) {
      return OrderQuote(ok: false, error: friendly(e));
    }
  }

  static Future<PlaceResult> placeOrder({
    required String businessId,
    required String mode,
    required Map<String, int> cart,
    String? promotionId,
    DateTime? scheduledFor,
    required String name,
    String? phone,
    String? address,
    String? reference,
    double? lat,
    double? lng,
    required String payment,
    double? payWith,
    String? notes,
  }) async {
    try {
      final r = Map<String, dynamic>.from(await _c.rpc('place_order', params: {
        'p_business_id': businessId,
        'p_mode': mode,
        'p_items': _items(cart),
        'p_promotion_id': promotionId,
        'p_scheduled_for': scheduledFor?.toUtc().toIso8601String(),
        'p_customer_name': name,
        'p_customer_phone': phone,
        'p_address': address,
        'p_address_reference': reference,
        'p_lat': lat,
        'p_lng': lng,
        'p_payment_method': payment,
        'p_pay_with': payWith,
        'p_notes': notes,
      }) as Map);
      if (r['success'] == true) return PlaceResult(id: r['id'] as String);
      return PlaceResult(error: r['error'] as String? ?? tr('No se pudo hacer el pedido'), closed: r['closed'] == true);
    } catch (e) {
      return PlaceResult(error: friendly(e));
    }
  }

  static Future<String?> cancelOrder(String id) async {
    try {
      final r = Map<String, dynamic>.from(await _c.rpc('cancel_my_order', params: {'p_order_id': id}) as Map);
      return r['success'] == true ? null : (r['error'] as String? ?? tr('No se pudo cancelar'));
    } catch (e) {
      return friendly(e);
    }
  }

  static Future<CustomerOrder?> order(String id) async {
    final row = await _c.from('orders').select(CustomerOrder.select).eq('id', id).maybeSingle();
    return row == null ? null : CustomerOrder.fromJson(row);
  }

  static Future<List<CustomerOrder>> myOrders() async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return const [];
    try {
      final rows = await _c
          .from('orders')
          .select(CustomerOrder.select)
          .eq('consumer_id', uid)
          .order('created_at', ascending: false)
          .limit(60);
      return (rows as List).map((r) => CustomerOrder.fromJson(r as Map<String, dynamic>)).toList();
    } catch (_) {
      return const [];
    }
  }

  // ── Appointments ─────────────────────────────────────────────────────────

  static Future<List<StaffMember>> staff(String businessId) async {
    try {
      final rows = await _c
          .from('business_staff')
          .select('id, name, title, bio, photo_url, service_ids')
          .eq('business_id', businessId)
          .eq('active', true)
          .order('sort_order')
          .order('created_at');
      return (rows as List).map((r) => StaffMember.fromJson(r as Map<String, dynamic>)).toList();
    } catch (_) {
      return const [];
    }
  }

  /// Free times on [day] (the business's local date).
  static Future<List<Slot>> slots(String businessId, String serviceId, DateTime day, {String? staffId}) async {
    final d = '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    final rows = await _c.rpc('appointment_slots', params: {
      'p_business_id': businessId,
      'p_service_id': serviceId,
      'p_date': d,
      'p_staff_id': staffId,
    });
    return [
      for (final r in (rows as List))
        Slot(DateTime.parse((r as Map)['starts_at'].toString()).toLocal(), (r['label'] ?? '').toString()),
    ];
  }

  static Future<PlaceResult> book({
    required String businessId,
    required String serviceId,
    required DateTime startsAt,
    String? staffId,
    String? promotionId,
    required String name,
    required String phone,
    String? notes,
  }) async {
    try {
      final r = Map<String, dynamic>.from(await _c.rpc('book_appointment', params: {
        'p_business_id': businessId,
        'p_service_id': serviceId,
        'p_starts_at': startsAt.toUtc().toIso8601String(),
        'p_staff_id': staffId,
        'p_promotion_id': promotionId,
        'p_customer_name': name,
        'p_customer_phone': phone,
        'p_notes': notes,
      }) as Map);
      if (r['success'] == true) return PlaceResult(id: r['id'] as String);
      return PlaceResult(error: r['error'] as String? ?? tr('No se pudo agendar'), closed: r['taken'] == true);
    } catch (e) {
      return PlaceResult(error: friendly(e));
    }
  }

  static Future<String?> cancelAppointment(String id) async {
    try {
      final r = Map<String, dynamic>.from(await _c.rpc('cancel_my_appointment', params: {'p_appointment_id': id}) as Map);
      return r['success'] == true ? null : (r['error'] as String? ?? tr('No se pudo cancelar'));
    } catch (e) {
      return friendly(e);
    }
  }

  static Future<CustomerAppointment?> appointment(String id) async {
    final row = await _c.from('appointments').select(CustomerAppointment.select).eq('id', id).maybeSingle();
    return row == null ? null : CustomerAppointment.fromJson(row);
  }

  static Future<List<CustomerAppointment>> myAppointments() async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return const [];
    try {
      final rows = await _c
          .from('appointments')
          .select(CustomerAppointment.select)
          .eq('consumer_id', uid)
          .order('starts_at', ascending: false)
          .limit(60);
      return (rows as List).map((r) => CustomerAppointment.fromJson(r as Map<String, dynamic>)).toList();
    } catch (_) {
      return const [];
    }
  }

  // ── Live updates ─────────────────────────────────────────────────────────

  /// Calls [onRow] with the new row whenever [table] row [id] changes.
  static RealtimeChannel watch(String table, String id, void Function(Map<String, dynamic> row) onRow) {
    return _c
        .channel('$table-$id')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: table,
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'id', value: id),
          callback: (p) => onRow(p.newRecord),
        )
        .subscribe();
  }

  static Future<void> unwatch(RealtimeChannel ch) => _c.removeChannel(ch);

  // ── Remembered contact details (this phone only) ─────────────────────────

  static const _kName = 'order.name', _kPhone = 'order.phone', _kAddress = 'order.address', _kRef = 'order.ref';

  static Future<Map<String, String>> remembered() async {
    final sp = await SharedPreferences.getInstance();
    return {
      'name': sp.getString(_kName) ?? '',
      'phone': sp.getString(_kPhone) ?? '',
      'address': sp.getString(_kAddress) ?? '',
      'ref': sp.getString(_kRef) ?? '',
    };
  }

  static Future<void> remember({String? name, String? phone, String? address, String? ref}) async {
    final sp = await SharedPreferences.getInstance();
    if (name != null && name.trim().isNotEmpty) await sp.setString(_kName, name.trim());
    if (phone != null && phone.trim().isNotEmpty) await sp.setString(_kPhone, phone.trim());
    if (address != null && address.trim().isNotEmpty) await sp.setString(_kAddress, address.trim());
    if (ref != null) await sp.setString(_kRef, ref.trim());
  }
}
