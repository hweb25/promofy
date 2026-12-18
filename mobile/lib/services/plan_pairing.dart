import 'package:geolocator/geolocator.dart';
import '../models/promotion.dart';
import 'package:promofy/config/i18n.dart';

/// "Completa tu plan": after one deal, a deal at another nearby business
/// that goes well with it (café → pan dulce, comida → postre o bar…).

/// For each kind of business, the kinds that complete the plan, best first.
const Map<String, List<String>> _goesWith = {
  'cafe': ['bakery', 'pastry', 'ice_cream', 'restaurant'],
  'restaurant': ['pastry', 'ice_cream', 'bar', 'cafe'],
  'bar': ['restaurant', 'food_truck', 'ice_cream'],
  'food_truck': ['bar', 'ice_cream', 'cafe'],
  'bakery': ['cafe', 'ice_cream'],
  'pastry': ['cafe', 'bar'],
  'ice_cream': ['restaurant', 'cafe', 'attraction'],
  'spa': ['cafe', 'restaurant', 'beauty'],
  'massage': ['cafe', 'spa', 'restaurant'],
  'beauty': ['womens_fashion', 'perfumery', 'cafe'],
  'gym': ['cafe', 'massage', 'restaurant'],
  'chiropractor': ['massage', 'spa', 'cafe'],
  'dentist': ['cafe', 'pharmacy'],
  'pharmacy': ['grocery', 'supermarket', 'cafe'],
  'supermarket': ['bakery', 'pharmacy', 'cafe'],
  'grocery': ['bakery', 'pharmacy'],
  'womens_fashion': ['beauty', 'perfumery', 'cafe'],
  'mens_fashion': ['beauty', 'perfumery', 'bar'],
  'perfumery': ['beauty', 'womens_fashion', 'mens_fashion', 'cafe'],
  'retail': ['cafe', 'restaurant', 'ice_cream'],
  'attraction': ['restaurant', 'ice_cream', 'cafe', 'bar'],
  'hotel': ['restaurant', 'bar', 'spa', 'attraction'],
  'other': ['cafe', 'restaurant', 'ice_cream'],
};

/// Why the second stop fits, by its kind of business.
Map<String, String> get _why => {
  'bakery': tr('Algo dulce para acompañar'),
  'pastry': tr('Para el postre'),
  'ice_cream': tr('Para el postre'),
  'cafe': tr('Un cafecito después'),
  'bar': tr('Para seguirla'),
  'restaurant': tr('Para comer después'),
  'food_truck': tr('Algo para picar'),
  'spa': tr('Para relajarte'),
  'massage': tr('Para relajarte'),
  'beauty': tr('Para verte bien'),
  'womens_fashion': tr('De compras'),
  'mens_fashion': tr('De compras'),
  'perfumery': tr('Un detalle'),
  'pharmacy': tr('De pasada'),
  'grocery': tr('De pasada'),
  'supermarket': tr('De pasada'),
  'attraction': tr('Plan para después'),
};

/// Stops further than this from the first business aren't suggested.
const double kPlanMaxMeters = 1500;

class PlanPick {
  final Promotion deal;

  /// From the first business to this one.
  final double meters;
  final String why;
  const PlanPick({required this.deal, required this.meters, required this.why});

  /// Walking time at ~80 m a minute ("2 min a pie").
  String get walk {
    final min = (meters / 80).ceil().clamp(1, 99);
    return tr('{0} min a pie', [min]);
  }

  String get distance => meters < 1000 ? '${(meters / 10).round() * 10} m' : '${(meters / 1000).toStringAsFixed(1)} km';
}

bool _usable(Promotion p) => p.isCurrentlyActive && !p.isBirthday && p.latitude != null && p.longitude != null;

/// Up to [max] deals from other nearby businesses that complete a plan
/// started at [base]'s business: one per business, best match first.
List<PlanPick> completeThePlan(Promotion base, Iterable<Promotion> pool, {int max = 3}) {
  final kinds = _goesWith[base.businessCategory] ?? _goesWith['other']!;
  // A deal opened from a link may come without the business's position:
  // take it from another of its deals in the list.
  var lat = base.latitude, lng = base.longitude;
  if (lat == null || lng == null) {
    for (final p in pool) {
      if (p.businessId == base.businessId && p.latitude != null && p.longitude != null) {
        lat = p.latitude;
        lng = p.longitude;
        break;
      }
    }
  }
  if (lat == null || lng == null) return const [];

  final picks = <({PlanPick pick, int rank})>[];
  final seen = <String>{};
  for (final p in pool) {
    if (p.businessId == base.businessId || !_usable(p)) continue;
    final rank = kinds.indexOf(p.businessCategory ?? '');
    if (rank < 0) continue;
    final m = Geolocator.distanceBetween(lat, lng, p.latitude!, p.longitude!);
    if (m > kPlanMaxMeters) continue;
    picks.add((pick: PlanPick(deal: p, meters: m, why: _why[p.businessCategory] ?? tr('Muy cerca')), rank: rank));
  }
  // Closest first, with a nudge toward the best-matching kind: each step
  // down the list counts as 250 m further away.
  picks.sort((a, b) => (a.pick.meters + a.rank * 250).compareTo(b.pick.meters + b.rank * 250));
  final out = <PlanPick>[];
  for (final x in picks) {
    if (!seen.add(x.pick.deal.businessId)) continue;
    out.add(x.pick);
    if (out.length == max) break;
  }
  return out;
}

/// A first deal and the stop that completes it.
class PlanPair {
  final Promotion first;
  final PlanPick next;
  const PlanPair(this.first, this.next);
}

/// Pairs for the deals list: the first deals of [list] (in its order), each
/// with its best match from [pool]. No business shows up twice.
List<PlanPair> planPairs(List<Promotion> list, Iterable<Promotion> pool, {int max = 6}) {
  final used = <String>{};
  final out = <PlanPair>[];
  for (final d in list.take(30)) {
    if (!_usable(d) || used.contains(d.businessId)) continue;
    final picks = completeThePlan(d, pool, max: 4).where((p) => !used.contains(p.deal.businessId));
    if (picks.isEmpty) continue;
    final next = picks.first;
    used
      ..add(d.businessId)
      ..add(next.deal.businessId);
    out.add(PlanPair(d, next));
    if (out.length == max) break;
  }
  return out;
}
