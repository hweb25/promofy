import 'ordering.dart';
import 'promotion.dart';
import 'package:promofy/config/i18n.dart';

/// What a customer sees about a business: its public details, the deals it
/// has running now and its menu (or price list).
class BusinessPage {
  final String id;
  final String name;
  final String? description;
  final String category;
  final String? logoUrl;
  final String? coverUrl;
  final String? phone;
  final String? website;
  final String address;
  final String city;
  final String country;
  final Map<String, dynamic> hours;
  final bool verified;
  final double? lat;
  final double? lng;
  final List<Promotion> deals;
  final List<MenuItem> menu;

  /// False when the menu table isn't there yet (database not updated).
  final bool menuAvailable;

  /// Pickup, delivery and appointments; null before the database update.
  final Fulfillment? fulfillment;

  const BusinessPage({
    required this.id,
    required this.name,
    this.description,
    required this.category,
    this.logoUrl,
    this.coverUrl,
    this.phone,
    this.website,
    required this.address,
    required this.city,
    required this.country,
    this.hours = const {},
    this.verified = false,
    this.lat,
    this.lng,
    this.deals = const [],
    this.menu = const [],
    this.menuAvailable = true,
    this.fulfillment,
  });

  factory BusinessPage.fromJson(
    Map<String, dynamic> j, {
    required List<Promotion> deals,
    required List<MenuItem> menu,
    required bool menuAvailable,
    Fulfillment? fulfillment,
    double? lat,
    double? lng,
  }) {
    String? clean(Object? v) {
      final s = v?.toString().trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    final street = [clean(j['address_line1']), clean(j['address_line2'])].whereType<String>().join(', ');
    final rawHours = j['operating_hours'];
    return BusinessPage(
      id: j['id'] as String,
      name: (j['name'] ?? '').toString(),
      description: clean(j['description'])?.replaceAll(RegExp(r'\s*\(demo\)\s*$'), ''),
      category: (j['category'] ?? 'other').toString(),
      logoUrl: clean(j['logo_url']),
      coverUrl: clean(j['cover_image_url']),
      phone: clean(j['phone']),
      website: clean(j['website']),
      address: street,
      city: clean(j['city']) ?? '',
      country: clean(j['country']) ?? 'MX',
      hours: rawHours is Map<String, dynamic> ? rawHours : const {},
      verified: j['is_verified'] == true,
      lat: lat ?? deals.where((d) => d.latitude != null).map((d) => d.latitude).firstOrNull,
      lng: lng ?? deals.where((d) => d.longitude != null).map((d) => d.longitude).firstOrNull,
      deals: deals,
      menu: menu,
      menuAvailable: menuAvailable,
      fulfillment: fulfillment,
    );
  }

  String get fullAddress => [address, city].where((s) => s.isNotEmpty).join(', ');

  /// MXN, EUR (Spain, France) or MAD (Morocco).
  String get currency => currencyFor(country);

  /// "$170" for Mexico, "3,80 €" for Spain and France, "45 DH" for Morocco,
  /// "Gratis" for 0.
  String price(double? v) {
    if (v == null) return '';
    if (v == 0) return tr('Gratis');
    return formatMoney(v, currency);
  }

  /// Things that can be ordered: a price and no duration.
  List<MenuItem> get orderable => menu.where((m) => m.orderable).toList();

  /// Services that can be booked: a duration.
  List<MenuItem> get services => menu.where((m) => m.bookable).toList();

  bool get canOrder => (fulfillment?.ordering ?? false) && orderable.isNotEmpty;
  bool get canPickup => canOrder && fulfillment!.pickup;
  bool get canDeliver => canOrder && fulfillment!.delivery;
  bool get canBook => (fulfillment?.appointments ?? false) && services.isNotEmpty;

  /// The menu grouped by section, in the business's order.
  List<(String, List<MenuItem>)> get menuSections {
    final out = <(String, List<MenuItem>)>[];
    for (final m in menu) {
      final s = m.section;
      if (out.isNotEmpty && out.last.$1 == s) {
        out.last.$2.add(m);
      } else {
        final i = out.indexWhere((e) => e.$1 == s);
        if (i >= 0) {
          out[i].$2.add(m);
        } else {
          out.add((s, [m]));
        }
      }
    }
    return out;
  }

  // ── Opening hours ──────────────────────────────────────────────────────

  static const weekdays = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];

  /// (open, close) as minutes from midnight, or null when closed that day.
  (int, int)? hoursOn(String day) {
    final d = hours[day];
    if (d is! Map) return null;
    final o = _minutes(d['open']), c = _minutes(d['close']);
    if (o == null || c == null) return null;
    return (o, c);
  }

  static int? _minutes(Object? t) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(t?.toString() ?? '');
    if (m == null) return null;
    final h = int.parse(m.group(1)!), min = int.parse(m.group(2)!);
    if (h > 24 || min > 59) return null;
    return h * 60 + min;
  }

  static String hhmm(int minutes) {
    final m = minutes % (24 * 60);
    return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  }

  /// "13:00 – 23:00", "Abierto 24 horas" or "Cerrado".
  String hoursLabel(String day) {
    final h = hoursOn(day);
    if (h == null) return tr('Cerrado');
    if (h.$1 == h.$2) return tr('Abierto 24 horas');
    return '${hhmm(h.$1)} – ${hhmm(h.$2)}';
  }

  bool get hasHours => weekdays.any((d) => hoursOn(d) != null);

  /// Open right now? Null when the business hasn't set its hours.
  /// Handles hours past midnight (e.g. 20:00 – 02:00).
  bool? openAt(DateTime now) {
    if (!hasHours) return null;
    final today = weekdays[now.weekday - 1];
    final yesterday = weekdays[(now.weekday + 5) % 7];
    final t = now.hour * 60 + now.minute;
    final h = hoursOn(today);
    if (h != null) {
      final (o, c) = h;
      if (o == c) return true;
      if (o < c ? (t >= o && t < c) : t >= o) return true;
    }
    final y = hoursOn(yesterday);
    if (y != null && y.$2 < y.$1 && t < y.$2) return true;
    return false;
  }

  /// "Abierto · cierra a las 23:00", "Cerrado · abre a las 13:00",
  /// "Cerrado · abre mañana a las 09:00"… Null without hours.
  String? statusLabel(DateTime now) {
    final open = openAt(now);
    if (open == null) return null;
    final today = weekdays[now.weekday - 1];
    final yesterday = weekdays[(now.weekday + 5) % 7];
    final t = now.hour * 60 + now.minute;
    if (open) {
      final y = hoursOn(yesterday);
      if (y != null && y.$2 < y.$1 && t < y.$2) return tr('cierra a las {0}', [hhmm(y.$2)]);
      final h = hoursOn(today)!;
      if (h.$1 == h.$2) return tr('24 horas');
      return tr('cierra a las {0}', [hhmm(h.$2)]);
    }
    final h = hoursOn(today);
    if (h != null && t < h.$1) return tr('abre a las {0}', [hhmm(h.$1)]);
    for (var i = 1; i <= 7; i++) {
      final d = weekdays[(now.weekday - 1 + i) % 7];
      final n = hoursOn(d);
      if (n != null) {
        final when = i == 1 ? tr('mañana') : _dayName[d]!.toLowerCase();
        return tr('abre {0} a las {1}', [when, hhmm(n.$1)]);
      }
    }
    return null;
  }

  static Map<String, String> get _dayName => {
    'monday': tr('Lunes'),
    'tuesday': tr('Martes'),
    'wednesday': tr('Miércoles'),
    'thursday': tr('Jueves'),
    'friday': tr('Viernes'),
    'saturday': tr('Sábado'),
    'sunday': tr('Domingo'),
  };

  static String dayName(String day) => _dayName[day] ?? day;
}

class MenuItem {
  final String id;
  final String section;
  final String name;
  final String? description;
  final double? price;
  final String? imageUrl;

  /// Minutes, for services that can be booked (migration 020).
  final int? durationMinutes;

  const MenuItem({
    required this.id,
    required this.section,
    required this.name,
    this.description,
    this.price,
    this.imageUrl,
    this.durationMinutes,
  });

  bool get bookable => durationMinutes != null;
  bool get orderable => durationMinutes == null && price != null;

  factory MenuItem.fromJson(Map<String, dynamic> j) {
    final d = j['description']?.toString().trim();
    final img = j['image_url']?.toString().trim();
    return MenuItem(
      id: j['id'].toString(),
      section: (j['section'] ?? '').toString().trim(),
      name: (j['name'] ?? '').toString(),
      description: (d == null || d.isEmpty) ? null : d,
      price: (j['price'] as num?)?.toDouble() ?? double.tryParse(j['price']?.toString() ?? ''),
      imageUrl: (img == null || img.isEmpty) ? null : img,
      durationMinutes: (j['duration_minutes'] as num?)?.toInt(),
    );
  }
}
