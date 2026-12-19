import 'ordering.dart';
import 'package:promofy/config/i18n.dart';
class Promotion {
  final String id;
  final String businessId;
  final String title;
  final String description;
  final String? imageUrl;
  final String? discountType;
  final double? discountValue;
  final double? originalPrice;
  final String status;
  final DateTime startsAt;
  final DateTime endsAt;
  final List<String> activeDays;
  final String? activeTimeStart;
  final String? activeTimeEnd;
  final int? maxTotalRedemptions;
  final int maxPerUser;
  final int currentRedemptions;

  // Joined fields from business
  final String? businessName;
  final String? businessLogo;
  final String? businessCategory;
  final double? latitude;
  final double? longitude;
  final double? distanceMeters;
  final int? geofenceRadius;
  final String? businessDescription;
  final String? businessAddress;
  final String? businessCity;

  /// Where the deal can be used (migration 020): in_store (a coupon shown at
  /// the counter), pickup, delivery, appointment. Older data = in store only.
  final List<String> channels;
  final double? minOrder;
  final String? menuItemId;

  /// Exclusive to customers from this level up (1 = everyone; migration 023).
  final int minLevel;

  /// What the business offers right now (from the deals view; false when
  /// paused or before 020).
  final bool businessOffersPickup;
  final bool businessOffersDelivery;
  final bool businessOffersAppointments;

  Promotion({
    required this.id,
    required this.businessId,
    required this.title,
    required this.description,
    this.imageUrl,
    this.discountType,
    this.discountValue,
    this.originalPrice,
    this.status = 'draft',
    required this.startsAt,
    required this.endsAt,
    this.activeDays = const ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'],
    this.activeTimeStart,
    this.activeTimeEnd,
    this.maxTotalRedemptions,
    this.maxPerUser = 1,
    this.minLevel = 1,
    this.currentRedemptions = 0,
    this.businessName,
    this.businessLogo,
    this.businessCategory,
    this.latitude,
    this.longitude,
    this.distanceMeters,
    this.geofenceRadius,
    this.businessDescription,
    this.businessAddress,
    this.businessCity,
    this.channels = const ['in_store'],
    this.minOrder,
    this.menuItemId,
    this.businessOffersPickup = false,
    this.businessOffersDelivery = false,
    this.businessOffersAppointments = false,
  });

  /// Same deal with another distance (e.g. measured from the user rather than
  /// from the middle of the map area that was searched). Null hides it.
  Promotion withDistance(double? meters) => Promotion(
        id: id,
        businessId: businessId,
        title: title,
        description: description,
        imageUrl: imageUrl,
        discountType: discountType,
        discountValue: discountValue,
        originalPrice: originalPrice,
        status: status,
        startsAt: startsAt,
        endsAt: endsAt,
        activeDays: activeDays,
        activeTimeStart: activeTimeStart,
        activeTimeEnd: activeTimeEnd,
        maxTotalRedemptions: maxTotalRedemptions,
        maxPerUser: maxPerUser,
        minLevel: minLevel,
        currentRedemptions: currentRedemptions,
        businessName: businessName,
        businessLogo: businessLogo,
        businessCategory: businessCategory,
        latitude: latitude,
        longitude: longitude,
        distanceMeters: meters,
        geofenceRadius: geofenceRadius,
        businessDescription: businessDescription,
        businessAddress: businessAddress,
        businessCity: businessCity,
        channels: channels,
        minOrder: minOrder,
        menuItemId: menuItemId,
        businessOffersPickup: businessOffersPickup,
        businessOffersDelivery: businessOffersDelivery,
        businessOffersAppointments: businessOffersAppointments,
      );

  factory Promotion.fromJson(Map<String, dynamic> json) {
    return Promotion(
      id: json['promotion_id'] ?? json['id'],
      businessId: json['business_id'] ?? '',
      title: json['title'],
      description: json['description'] ?? '',
      imageUrl: json['image_url'],
      discountType: json['discount_type'],
      discountValue: (json['discount_value'] as num?)?.toDouble(),
      originalPrice: (json['original_price'] as num?)?.toDouble(),
      status: json['status'] ?? 'active',
      startsAt: DateTime.parse(json['starts_at']),
      endsAt: DateTime.parse(json['ends_at']),
      activeDays: (json['active_days'] as List?)?.cast<String>() ?? [],
      activeTimeStart: json['active_time_start'],
      activeTimeEnd: json['active_time_end'],
      maxTotalRedemptions: json['max_total_redemptions'],
      maxPerUser: json['max_per_user'] ?? 1,
      minLevel: (json['min_level'] as num?)?.toInt() ?? 1,
      currentRedemptions: json['current_redemptions'] ?? 0,
      businessName: json['business_name'],
      businessLogo: json['business_logo'],
      businessCategory: json['business_category'],
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      distanceMeters: (json['distance_meters'] as num?)?.toDouble(),
      geofenceRadius: json['geofence_radius'],
      businessDescription: _clean(json['business_description']),
      businessAddress: _clean(json['business_address']),
      businessCity: _clean(json['business_city']),
      channels: (json['channels'] as List?)?.map((e) => e.toString()).toList() ?? const ['in_store'],
      minOrder: (json['min_order'] as num?)?.toDouble(),
      menuItemId: json['menu_item_id'] as String?,
      businessOffersPickup: json['business_offers_pickup'] == true,
      businessOffersDelivery: json['business_offers_delivery'] == true,
      businessOffersAppointments: json['business_offers_appointments'] == true,
    );
  }

  /// Trims, drops empty text and the " (demo)" mark on the demo places.
  static String? _clean(Object? v) {
    final s = v?.toString().replaceAll(RegExp(r'\s*\(demo\)\s*$'), '').trim();
    return (s == null || s.isEmpty) ? null : s;
  }

  Map<String, dynamic> toJson() => {
    'business_id': businessId,
    'title': title,
    'description': description,
    'image_url': imageUrl,
    'discount_type': discountType,
    'discount_value': discountValue,
    'original_price': originalPrice,
    'status': status,
    'starts_at': startsAt.toIso8601String(),
    'ends_at': endsAt.toIso8601String(),
    'active_days': activeDays,
    'active_time_start': activeTimeStart,
    'active_time_end': activeTimeEnd,
    'max_total_redemptions': maxTotalRedemptions,
    'max_per_user': maxPerUser,
    'min_level': minLevel,
  };

  /// Everything needed to show the deal again later on this phone (saved
  /// deals), in the same shape [Promotion.fromJson] reads.
  Map<String, dynamic> toCache() => {
        ...toJson(),
        'id': id,
        'current_redemptions': currentRedemptions,
        'business_name': businessName,
        'business_logo': businessLogo,
        'business_category': businessCategory,
        'latitude': latitude,
        'longitude': longitude,
        'business_description': businessDescription,
        'business_address': businessAddress,
        'business_city': businessCity,
        'channels': channels,
        'min_order': minOrder,
        'menu_item_id': menuItemId,
      };

  String get formattedDistance {
    if (distanceMeters == null) return '';
    if (distanceMeters! < 1000) {
      return '${distanceMeters!.round()} m';
    }
    if (distanceMeters! < 100000) {
      return '${(distanceMeters! / 1000).toStringAsFixed(1)} km';
    }
    return '${(distanceMeters! / 1000).round()} km';
  }

  String get discountLabel {
    if (discountType == 'percentage') return discountValue == null ? tr('% OFF') : '-${discountValue!.round()}%';
    if (discountType == 'bogo') return '2x1';
    if (discountType == 'fixed') return discountValue == null ? tr('\$ OFF') : '-${formatMoney(discountValue!.roundToDouble(), currency)}';
    if (discountType == 'free_item') return tr('GRATIS');
    if (discountType == 'three_for_two') return '3x2';
    if (discountType == 'birthday') return tr('CUMPLE');
    if (discountType == 'free_delivery') return tr('ENVÍO GRATIS');
    return title;
  }

  /// A coupon to show at the counter (the classic Promofy deal).
  bool get inStore => channels.contains('in_store');

  /// Usable on a pickup / delivery order or an appointment the business offers now.
  bool get forPickup => channels.contains('pickup') && businessOffersPickup;
  bool get forDelivery => channels.contains('delivery') && businessOffersDelivery;
  bool get forAppointment => channels.contains('appointment') && businessOffersAppointments;
  bool get orderable => forPickup || forDelivery || forAppointment;

  /// Birthday deals: only claimable in the week around the customer's birthday.
  bool get isBirthday => discountType == 'birthday';

  bool get isCurrentlyActive {
    final now = DateTime.now();
    return status == 'active' && now.isAfter(startsAt) && now.isBefore(endsAt);
  }

  // ── Value & scarcity helpers ────────────────────────────────────────────────
  // Centralized so savings/scarcity read identically on every screen.

  /// The business's currency, from where it is (promotions don't carry the
  /// country): Morocco → DH, Spain/France → €, Mexico → $.
  String get currency =>
      currencyFor(latitude == null || longitude == null ? null : countryAt(latitude!, longitude!));

  String _money(double v) => formatMoney(v, currency);

  /// The post-discount price, when an [originalPrice] and a computable discount
  /// are available. Null for discount types we can't price (e.g. bogo).
  double? get discountedPrice {
    final orig = originalPrice;
    if (orig == null) return null;
    switch (discountType) {
      case 'percentage':
        if (discountValue == null) return null;
        return orig * (1 - discountValue! / 100);
      case 'fixed':
        if (discountValue == null) return null;
        final d = orig - discountValue!;
        return d < 0 ? 0 : d;
      case 'free_item':
        return 0;
      case 'birthday':
        // No value means the item is free; otherwise it's a % off.
        if (discountValue == null) return 0;
        return orig * (1 - discountValue! / 100);
      default:
        return null;
    }
  }

  /// Absolute amount saved versus [originalPrice], if computable and positive.
  double? get savedAmount {
    final orig = originalPrice;
    final disc = discountedPrice;
    if (orig == null || disc == null) return null;
    final saved = orig - disc;
    return saved > 0 ? saved : null;
  }

  String? get originalPriceLabel =>
      originalPrice == null ? null : _money(originalPrice!);

  String? get discountedPriceLabel {
    final d = discountedPrice;
    return d == null ? null : _money(d);
  }

  String? get savedAmountLabel {
    final s = savedAmount;
    return s == null ? null : _money(s);
  }

  /// Redemptions still available, when a total cap is set.
  int? get remainingRedemptions => maxTotalRedemptions == null
      ? null
      : (maxTotalRedemptions! - currentRedemptions);

  /// True when stock is scarce enough to warrant an urgency nudge.
  bool get isLowStock {
    final r = remainingRedemptions;
    if (r == null) return false;
    return r > 0 &&
        (r <= 10 ||
            (maxTotalRedemptions! > 0 && r / maxTotalRedemptions! <= 0.2));
  }
}
