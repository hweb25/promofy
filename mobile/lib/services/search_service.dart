import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'supabase_service.dart';
import 'package:promofy/config/i18n.dart';

/// A business found by the map's search bar, and why it matched.
class BusinessHit {
  final String id;
  final String name;
  final String category;
  final String? logoUrl;
  final String city;
  final double? lat;
  final double? lng;
  final double? distanceMeters;
  final int activeDeals;

  /// name, deal, menu, category or about (description / address).
  final String matchKind;

  /// The deal title or menu item that matched, when that's what it was.
  final String? matched;

  const BusinessHit({
    required this.id,
    required this.name,
    required this.category,
    this.logoUrl,
    this.city = '',
    this.lat,
    this.lng,
    this.distanceMeters,
    this.activeDeals = 0,
    this.matchKind = 'name',
    this.matched,
  });

  factory BusinessHit.fromJson(Map<String, dynamic> j) => BusinessHit(
        id: (j['business_id'] ?? j['id']).toString(),
        name: (j['name'] ?? '').toString(),
        category: (j['category'] ?? 'other').toString(),
        logoUrl: j['logo_url'] as String?,
        city: (j['city'] ?? '').toString(),
        lat: (j['latitude'] as num?)?.toDouble(),
        lng: (j['longitude'] as num?)?.toDouble(),
        distanceMeters: (j['distance_meters'] as num?)?.toDouble(),
        activeDeals: (j['active_deals'] as num?)?.toInt() ?? 0,
        matchKind: (j['match_kind'] ?? 'name').toString(),
        matched: j['matched'] as String?,
      );
}

/// A place (neighbourhood, street, postal code…) found in OpenStreetMap.
class PlaceHit {
  final String name;
  final String detail;
  final double lat;
  final double lng;
  const PlaceHit(this.name, this.detail, this.lat, this.lng);
}

class SearchService {
  SearchService._();

  /// Businesses matching [q] by name, live deals, menu, kind of business,
  /// description or address, nearest to ([lat], [lng]) first.
  static Future<List<BusinessHit>> businesses(String q, {double? lat, double? lng}) async {
    final term = q.trim();
    if (term.length < 2) return const [];
    final c = SupabaseService.client;
    try {
      final rows = await c.rpc('search_businesses', params: {
        'q': term,
        'near_lat': lat,
        'near_lng': lng,
        'max_results': 8,
      });
      return (rows as List).map((r) => BusinessHit.fromJson(r as Map<String, dynamic>)).toList();
    } catch (_) {
      // Database not updated yet (no search_businesses): match names only.
      final safe = term.replaceAll(RegExp(r'[%_,()*\\]'), ' ').trim();
      if (safe.length < 2) return const [];
      final rows = await c
          .from('businesses')
          .select('id, name, category, logo_url, city')
          .eq('is_active', true)
          .ilike('name', '%$safe%')
          .limit(8);
      return (rows as List).map((r) => BusinessHit.fromJson(r as Map<String, dynamic>)).toList();
    }
  }

  /// Looks a place up in OpenStreetMap (Nominatim). Called only when the
  /// person presses search, never while typing, as Nominatim's rules ask.
  static Future<PlaceHit?> place(String q) async {
    final term = q.trim();
    if (term.length < 2) return null;
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': term,
      'format': 'jsonv2',
      'limit': '1',
      'accept-language': appLang.code,
      'countrycodes': 'mx,es,fr,ma',
    });
    final res = await http.get(uri, headers: {
      if (!kIsWeb) 'User-Agent': 'Promofy/1.0 (com.promofy.app)',
      'Accept': 'application/json',
    }).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return null;
    final list = jsonDecode(utf8.decode(res.bodyBytes));
    if (list is! List || list.isEmpty) return null;
    final p = list.first as Map<String, dynamic>;
    final lat = double.tryParse('${p['lat']}');
    final lng = double.tryParse('${p['lon']}');
    if (lat == null || lng == null) return null;
    final full = (p['display_name'] ?? term).toString();
    final parts = full.split(',').map((s) => s.trim()).toList();
    return PlaceHit(parts.first, parts.skip(1).take(2).join(', '), lat, lng);
  }
}
