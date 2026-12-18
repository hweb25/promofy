import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/business_page.dart';
import '../models/ordering.dart';
import '../models/promotion.dart';
import '../services/supabase_service.dart';
import 'package:promofy/config/i18n.dart';

/// Thrown when the business is gone or no longer active.
class BusinessGone implements Exception {
  const BusinessGone();
}

final _publicColumns = 'id, name, description, category, logo_url, cover_image_url, phone, website, address_line1, address_line2, city, state, postal_code, country, operating_hours, is_verified';

/// A business's public page: details, the deals it has running now and its
/// menu. Loaded in parallel; a missing menu table (database not updated yet)
/// only hides the menu.
final businessPageProvider = FutureProvider.autoDispose.family<BusinessPage, String>((ref, id) async {
  final c = SupabaseService.client;

  final businessF = c.from('businesses').select(_publicColumns).eq('id', id).eq('is_active', true).maybeSingle();
  final dealsF = c
      .from('active_promotions_view')
      .select()
      .eq('business_id', id)
      .order('created_at', ascending: false)
      .limit(50);
  Future<(List<MenuItem>, bool)> menuF() async {
    Future<List<MenuItem>> load(String cols) async {
      final rows = await c
          .from('menu_items')
          .select(cols)
          .eq('business_id', id)
          .order('sort_order')
          .order('created_at')
          .limit(300);
      return (rows as List).map((r) => MenuItem.fromJson(r as Map<String, dynamic>)).toList();
    }

    final cols = 'id, section, name, description, price, image_url, sort_order';
    try {
      return (await load('$cols, duration_minutes'), true);
    } catch (_) {
      // Before the database update (no durations yet).
      try {
        return (await load(cols), true);
      } catch (_) {
        return (const <MenuItem>[], false);
      }
    }
  }

  Future<Fulfillment?> fulfillmentF() async {
    try {
      final row = await c.from('businesses').select(Fulfillment.columns).eq('id', id).maybeSingle();
      return row == null ? null : Fulfillment.fromJson(row);
    } catch (_) {
      return null;
    }
  }

  final results = await Future.wait<Object?>([businessF, dealsF, menuF(), fulfillmentF()]);
  final b = results[0] as Map<String, dynamic>?;
  if (b == null) throw const BusinessGone();

  final deals = (results[1] as List).map((r) => Promotion.fromJson(r as Map<String, dynamic>)).toList();
  final (menu, menuOk) = results[2] as (List<MenuItem>, bool);

  return BusinessPage.fromJson(b,
      deals: deals, menu: menu, menuAvailable: menuOk, fulfillment: results[3] as Fulfillment?);
});
