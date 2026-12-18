import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;
import 'supabase_service.dart';
import '../models/business.dart';
import 'package:promofy/config/i18n.dart';

class BusinessService {
  final _client = SupabaseService.client;

  // The owner's business. An owner can end up with more than one row, so take
  // the newest instead of failing. Only "no rows" means "no business yet": a
  // network error is thrown so the screen offers a retry rather than the
  // set-up form (which would create another business).
  Future<Business?> getMyBusiness() async {
    final userId = SupabaseService.currentUserId;
    if (userId == null) return null;

    final rows =
        await _client.from('businesses').select().eq('owner_id', userId).order('created_at', ascending: false).limit(1);

    if (rows.isEmpty) return null;
    return Business.fromJson(rows.first);
  }

  // All of the owner's businesses (stores), newest first.
  Future<List<Business>> getMyBusinesses() async {
    final userId = SupabaseService.currentUserId;
    if (userId == null) return [];
    final rows = await _client.from('businesses').select().eq('owner_id', userId).order('created_at', ascending: false);
    return (rows as List).map((r) => Business.fromJson(Map<String, dynamic>.from(r))).toList();
  }

  // Create business
  Future<Business> createBusiness(Map<String, dynamic> data) async {
    // Build PostGIS point from lat/lng
    final lat = data.remove('latitude');
    final lng = data.remove('longitude');
    data['location'] = 'POINT($lng $lat)';
    data['owner_id'] = SupabaseService.currentUserId;

    final response = await _client.from('businesses').insert(data).select().single();

    return Business.fromJson(response);
  }

  // Update business
  Future<void> updateBusiness(String id, Map<String, dynamic> data) async {
    if (data.containsKey('latitude') && data.containsKey('longitude')) {
      final lat = data.remove('latitude');
      final lng = data.remove('longitude');
      data['location'] = 'POINT($lng $lat)';
    }

    await _client.from('businesses').update(data).eq('id', id);
  }

  // Get business analytics
  Future<Map<String, dynamic>> getAnalytics(String businessId) async {
    final response = await _client.from('business_analytics_summary').select().eq('business_id', businessId).single();

    return response;
  }

  // Get analytics for date range
  Future<List<Map<String, dynamic>>> getAnalyticsEvents({
    required String businessId,
    required DateTime startDate,
    required DateTime endDate,
    String? eventType,
  }) async {
    var query = _client
        .from('analytics_events')
        .select()
        .eq('business_id', businessId)
        .gte('created_at', startDate.toIso8601String())
        .lte('created_at', endDate.toIso8601String());

    if (eventType != null) {
      query = query.eq('event_type', eventType);
    }

    final response = await query.order('created_at', ascending: false);
    return (response as List).cast<Map<String, dynamic>>();
  }

  // Upload a new logo and save it on the business; returns its public URL.
  Future<String> uploadLogo(String businessId, Uint8List bytes, String ext, String mime) async {
    final path = 'businesses/$businessId/logo_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _client.storage
        .from('business-assets')
        .uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mime, upsert: true));
    final url = _client.storage.from('business-assets').getPublicUrl(path);
    await _client.from('businesses').update({'logo_url': url}).eq('id', businessId);
    return url;
  }
}
