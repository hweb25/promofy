import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/ordering.dart';
import 'ordering_service.dart';
import 'supabase_service.dart';

/// The owner's side of orders and appointments (migration 020): what came in,
/// and the moves the database allows from each status.
class InboxService {
  static SupabaseClient get _c => SupabaseService.client;

  static const openOrder = ['pending', 'accepted', 'ready', 'on_the_way'];

  /// Today's orders plus every order still open, newest first.
  static Future<List<CustomerOrder>> orders(String businessId) async {
    final now = DateTime.now();
    final since = DateTime(now.year, now.month, now.day).toUtc().toIso8601String();
    final rows = await _c
        .from('orders')
        .select('*')
        .eq('business_id', businessId)
        .or('created_at.gte.$since,status.in.(${openOrder.join(',')})')
        .order('created_at', ascending: false)
        .limit(200);
    return (rows as List).map((r) => CustomerOrder.fromJson(r as Map<String, dynamic>)).toList();
  }

  /// Appointments from the start of today to two weeks ahead, plus any request still waiting.
  static Future<List<CustomerAppointment>> appointments(String businessId) async {
    final now = DateTime.now();
    final from = DateTime(now.year, now.month, now.day).toUtc().toIso8601String();
    final to = DateTime(now.year, now.month, now.day + 15).toUtc().toIso8601String();
    final rows = await _c
        .from('appointments')
        .select('*')
        .eq('business_id', businessId)
        .gte('starts_at', from)
        .lt('starts_at', to)
        .order('starts_at')
        .limit(300);
    return (rows as List).map((r) => CustomerAppointment.fromJson(r as Map<String, dynamic>)).toList();
  }

  /// How many orders and appointment requests wait for an answer.
  static Future<int> waiting(String businessId) async {
    try {
      final o = await _c.from('orders').select('id').eq('business_id', businessId).eq('status', 'pending').count(CountOption.exact);
      final a = await _c
          .from('appointments')
          .select('id')
          .eq('business_id', businessId)
          .eq('status', 'requested')
          .count(CountOption.exact);
      return o.count + a.count;
    } catch (_) {
      return 0;
    }
  }

  /// null when it worked, else the reason.
  static Future<String?> setOrder(String id, String status, {String? note, int? minutes}) async {
    try {
      final r = Map<String, dynamic>.from(await _c.rpc('set_order_status', params: {
        'p_order_id': id,
        'p_status': status,
        'p_note': note,
        'p_minutes': minutes,
      }) as Map);
      return r['success'] == true ? null : (r['error'] as String? ?? 'Error');
    } catch (e) {
      return OrderingService.friendly(e);
    }
  }

  static Future<String?> setAppointment(String id, String status, {String? note}) async {
    try {
      final r = Map<String, dynamic>.from(await _c.rpc('set_appointment_status', params: {
        'p_appointment_id': id,
        'p_status': status,
        'p_note': note,
        'p_staff_id': null,
      }) as Map);
      return r['success'] == true ? null : (r['error'] as String? ?? 'Error');
    } catch (e) {
      return OrderingService.friendly(e);
    }
  }

  static Future<String?> updateSettings(String businessId, Map<String, dynamic> change) async {
    try {
      await _c.from('businesses').update(change).eq('id', businessId);
      return null;
    } catch (e) {
      return OrderingService.friendly(e);
    }
  }

  /// Calls [onChange] whenever an order or appointment of the business is added or changes.
  static RealtimeChannel watch(String businessId, void Function(String table, PostgresChangeEvent event) onChange) {
    final filter = PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'business_id', value: businessId);
    return _c
        .channel('inbox-$businessId-${DateTime.now().millisecondsSinceEpoch}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'orders',
          filter: filter,
          callback: (p) => onChange('orders', p.eventType),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'appointments',
          filter: filter,
          callback: (p) => onChange('appointments', p.eventType),
        )
        .subscribe();
  }

  static Future<void> unwatch(RealtimeChannel ch) => _c.removeChannel(ch);
}
