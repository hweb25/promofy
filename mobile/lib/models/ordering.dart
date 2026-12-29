import 'package:promofy/config/i18n.dart';
// Pickup, delivery and appointments (database migration 020).

double? _d(Object? v) => v == null ? null : (v as num).toDouble();
String? _addr(Map<String, dynamic>? b) {
  if (b == null) return null;
  final s = [b['address_line1'], b['city']].whereType<String>().where((x) => x.trim().isNotEmpty).join(', ');
  return s.isEmpty ? null : s;
}

DateTime? _t(Object? v) => v == null ? null : DateTime.parse(v.toString()).toLocal();

/// Currency of a country: Morocco → MAD, Spain/France → EUR, else MXN.
String currencyFor(String? country) => switch (country) {
      'MA' => 'MAD',
      'ES' || 'FR' => 'EUR',
      _ => 'MXN',
    };

/// "$120", "$45.50", "3,80 €", "45 DH".
String formatMoney(num? v, String currency) {
  if (v == null) return '';
  final x = v.toDouble();
  final whole = x == x.roundToDouble();
  if (currency == 'EUR' || currency == 'MAD') {
    final n = whole ? x.round().toString() : x.toStringAsFixed(2).replaceAll('.', ',');
    return currency == 'EUR' ? '$n €' : '$n DH';
  }
  return whole ? '\$${x.round()}' : '\$${x.toStringAsFixed(2)}';
}

/// How a business sells besides in-store coupons.
class Fulfillment {
  final bool pickup;
  final bool delivery;
  final bool appointments;
  final bool paused;
  final double radiusKm;
  final double deliveryFee;
  final double deliveryMinOrder;
  final int pickupMinutes;
  final int deliveryMinutes;
  final List<String> payments;
  final bool autoConfirm;

  const Fulfillment({
    this.pickup = false,
    this.delivery = false,
    this.appointments = false,
    this.paused = false,
    this.radiusKm = 3,
    this.deliveryFee = 0,
    this.deliveryMinOrder = 0,
    this.pickupMinutes = 20,
    this.deliveryMinutes = 45,
    this.payments = const ['cash', 'card'],
    this.autoConfirm = false,
  });

  static final columns = 'offers_pickup, offers_delivery, offers_appointments, orders_paused, delivery_radius_km, delivery_fee, delivery_min_order, pickup_minutes, delivery_minutes, payment_methods, auto_confirm_appointments';

  factory Fulfillment.fromJson(Map<String, dynamic> j) => Fulfillment(
        pickup: j['offers_pickup'] == true,
        delivery: j['offers_delivery'] == true,
        appointments: j['offers_appointments'] == true,
        paused: j['orders_paused'] == true,
        radiusKm: _d(j['delivery_radius_km']) ?? 3,
        deliveryFee: _d(j['delivery_fee']) ?? 0,
        deliveryMinOrder: _d(j['delivery_min_order']) ?? 0,
        pickupMinutes: (j['pickup_minutes'] as num?)?.toInt() ?? 20,
        deliveryMinutes: (j['delivery_minutes'] as num?)?.toInt() ?? 45,
        payments: (j['payment_methods'] as List?)?.map((e) => e.toString()).toList() ?? const ['cash', 'card'],
        autoConfirm: j['auto_confirm_appointments'] == true,
      );

  bool get ordering => (pickup || delivery) && !paused;
  bool get any => pickup || delivery || appointments;
}

final paymentLabels = {'cash': tr('Efectivo'), 'card': tr('Tarjeta'), 'transfer': tr('Transferencia')};

/// Server-side totals for a cart (quote_order).
class OrderQuote {
  final bool ok;
  final String? error;
  final bool promotionError;
  final double subtotal;
  final double discount;
  final double deliveryFee;
  final double deliveryFeeWaived;
  final double total;
  final String currency;
  final String? promotionTitle;
  final bool promotionManual;
  final int? etaMinutes;
  final int? distanceM;

  const OrderQuote({
    required this.ok,
    this.error,
    this.promotionError = false,
    this.subtotal = 0,
    this.discount = 0,
    this.deliveryFee = 0,
    this.deliveryFeeWaived = 0,
    this.total = 0,
    this.currency = 'MXN',
    this.promotionTitle,
    this.promotionManual = false,
    this.etaMinutes,
    this.distanceM,
  });

  factory OrderQuote.fromJson(Map<String, dynamic> j) => OrderQuote(
        ok: j['ok'] == true,
        error: j['error'] as String?,
        promotionError: j['promotion_error'] == true,
        subtotal: _d(j['subtotal']) ?? 0,
        discount: _d(j['discount']) ?? 0,
        deliveryFee: _d(j['delivery_fee']) ?? 0,
        deliveryFeeWaived: _d(j['delivery_fee_waived']) ?? 0,
        total: _d(j['total']) ?? 0,
        currency: (j['currency'] as String?) ?? 'MXN',
        promotionTitle: j['promotion_title'] as String?,
        promotionManual: j['promotion_manual'] == true,
        etaMinutes: (j['eta_minutes'] as num?)?.toInt(),
        distanceM: (j['distance_m'] as num?)?.toInt(),
      );
}

class OrderLine {
  final String id;
  final String name;
  final double price;
  final int qty;
  final double total;
  const OrderLine({required this.id, required this.name, required this.price, required this.qty, required this.total});

  factory OrderLine.fromJson(Map<String, dynamic> j) => OrderLine(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        price: _d(j['price']) ?? 0,
        qty: (j['qty'] as num?)?.toInt() ?? 1,
        total: _d(j['total']) ?? 0,
      );
}

/// A customer's order.
class CustomerOrder {
  final String id;
  final String businessId;
  final String? businessName;
  final String? businessLogo;
  final String? businessPhone;
  final String? businessAddress;
  final int number;
  final String mode; // pickup | delivery
  final String status;
  final List<OrderLine> items;
  final double subtotal;
  final double discount;
  final double deliveryFee;
  final double total;
  final String currency;
  final String? promotionTitle;
  final bool promotionManual;
  final DateTime? scheduledFor;
  final DateTime? eta;
  final String? address;
  final String? addressReference;
  final String paymentMethod;
  final double? payWith;
  final String? notes;
  final String? statusNote;
  final DateTime createdAt;
  final DateTime? acceptedAt;
  final DateTime? readyAt;
  final DateTime? completedAt;
  final String? customerName;
  final String? customerPhone;

  const CustomerOrder({
    required this.id,
    required this.businessId,
    this.businessName,
    this.businessLogo,
    this.businessPhone,
    this.businessAddress,
    required this.number,
    required this.mode,
    required this.status,
    this.items = const [],
    this.subtotal = 0,
    this.discount = 0,
    this.deliveryFee = 0,
    this.total = 0,
    this.currency = 'MXN',
    this.promotionTitle,
    this.promotionManual = false,
    this.scheduledFor,
    this.eta,
    this.address,
    this.addressReference,
    this.paymentMethod = 'cash',
    this.payWith,
    this.notes,
    this.statusNote,
    required this.createdAt,
    this.acceptedAt,
    this.readyAt,
    this.completedAt,
    this.customerName,
    this.customerPhone,
  });

  static final select = '*, businesses(name, logo_url, phone, address_line1, city)';

  /// [old] keeps the business fields when a realtime update (orders row only) arrives.
  factory CustomerOrder.fromJson(Map<String, dynamic> j, {CustomerOrder? old}) {
    final b = j['businesses'] as Map<String, dynamic>?;
    return CustomerOrder(
      id: j['id'] as String,
      businessId: j['business_id'] as String,
      businessName: b?['name'] as String? ?? old?.businessName,
      businessLogo: b?['logo_url'] as String? ?? old?.businessLogo,
      businessPhone: b?['phone'] as String? ?? old?.businessPhone,
      businessAddress: _addr(b) ?? old?.businessAddress,
      number: (j['number'] as num?)?.toInt() ?? 0,
      mode: (j['mode'] ?? 'pickup').toString(),
      status: (j['status'] ?? 'pending').toString(),
      items: ((j['items'] as List?) ?? const []).map((e) => OrderLine.fromJson(e as Map<String, dynamic>)).toList(),
      subtotal: _d(j['subtotal']) ?? 0,
      discount: _d(j['discount']) ?? 0,
      deliveryFee: _d(j['delivery_fee']) ?? 0,
      total: _d(j['total']) ?? 0,
      currency: (j['currency'] as String?) ?? 'MXN',
      promotionTitle: j['promotion_title'] as String?,
      promotionManual: j['promotion_manual'] == true,
      scheduledFor: _t(j['scheduled_for']),
      eta: _t(j['eta']),
      address: j['delivery_address'] as String?,
      addressReference: j['delivery_reference'] as String?,
      paymentMethod: (j['payment_method'] ?? 'cash').toString(),
      payWith: _d(j['pay_with']),
      notes: j['notes'] as String?,
      statusNote: j['status_note'] as String?,
      createdAt: _t(j['created_at']) ?? DateTime.now(),
      acceptedAt: _t(j['accepted_at']),
      readyAt: _t(j['ready_at']),
      completedAt: _t(j['completed_at']),
      customerName: j['customer_name'] as String?,
      customerPhone: j['customer_phone'] as String?,
    );
  }

  bool get delivery => mode == 'delivery';
  bool get open => const {'pending', 'accepted', 'ready', 'on_the_way'}.contains(status);
  bool get cancellable => status == 'pending';
  int get itemCount => items.fold(0, (a, l) => a + l.qty);

  String get modeLabel => delivery ? tr('A domicilio') : tr('Para recoger');

  String get statusLabel => switch (status) {
        'pending' => tr('Esperando al negocio'),
        'accepted' => tr('Preparando tu pedido'),
        'ready' => delivery ? tr('Listo, sale en un momento') : tr('Listo para recoger'),
        'on_the_way' => tr('En camino'),
        'completed' => delivery ? tr('Entregado') : tr('Recogido'),
        'rejected' => tr('Rechazado'),
        'cancelled' => tr('Cancelado'),
        _ => status,
      };
}

/// A customer's appointment.
class CustomerAppointment {
  final String id;
  final String businessId;
  final String? businessName;
  final String? businessLogo;
  final String? businessPhone;
  final String? businessAddress;
  final String? staffName;
  final String serviceName;
  final int durationMinutes;
  final double? price;
  final double discount;
  final double? total;
  final String currency;
  final String? promotionTitle;
  final DateTime startsAt;
  final DateTime endsAt;
  final String status;
  final String? notes;
  final String? statusNote;
  final DateTime createdAt;
  final String? customerName;
  final String? customerPhone;

  const CustomerAppointment({
    required this.id,
    required this.businessId,
    this.businessName,
    this.businessLogo,
    this.businessPhone,
    this.businessAddress,
    this.staffName,
    required this.serviceName,
    required this.durationMinutes,
    this.price,
    this.discount = 0,
    this.total,
    this.currency = 'MXN',
    this.promotionTitle,
    required this.startsAt,
    required this.endsAt,
    required this.status,
    this.notes,
    this.statusNote,
    required this.createdAt,
    this.customerName,
    this.customerPhone,
  });

  static final select = '*, businesses(name, logo_url, phone, address_line1, city)';

  factory CustomerAppointment.fromJson(Map<String, dynamic> j, {CustomerAppointment? old}) {
    final b = j['businesses'] as Map<String, dynamic>?;
    final addr = b == null ? null : [b['address_line1'], b['city']].whereType<String>().where((s) => s.trim().isNotEmpty).join(', ');
    return CustomerAppointment(
      id: j['id'] as String,
      businessId: j['business_id'] as String,
      businessName: b?['name'] as String? ?? old?.businessName,
      businessLogo: b?['logo_url'] as String? ?? old?.businessLogo,
      businessPhone: b?['phone'] as String? ?? old?.businessPhone,
      businessAddress: (addr != null && addr.isNotEmpty) ? addr : old?.businessAddress,
      staffName: j['staff_name'] as String?,
      serviceName: (j['service_name'] ?? '').toString(),
      durationMinutes: (j['duration_minutes'] as num?)?.toInt() ?? 30,
      price: _d(j['price']),
      discount: _d(j['discount']) ?? 0,
      total: _d(j['total']),
      currency: (j['currency'] as String?) ?? 'MXN',
      promotionTitle: j['promotion_title'] as String?,
      startsAt: _t(j['starts_at'])!,
      endsAt: _t(j['ends_at'])!,
      status: (j['status'] ?? 'requested').toString(),
      notes: j['notes'] as String?,
      statusNote: j['status_note'] as String?,
      createdAt: _t(j['created_at']) ?? DateTime.now(),
      customerName: j['customer_name'] as String?,
      customerPhone: j['customer_phone'] as String?,
    );
  }

  bool get upcoming => const {'requested', 'confirmed'}.contains(status) && endsAt.isAfter(DateTime.now());
  bool get cancellable => upcoming && startsAt.isAfter(DateTime.now());

  String get statusLabel => switch (status) {
        'requested' => tr('Esperando confirmación'),
        'confirmed' => tr('Confirmada'),
        'completed' => tr('Atendida'),
        'no_show' => tr('No asististe'),
        'declined' => tr('No disponible'),
        'cancelled' => tr('Cancelada'),
        _ => status,
      };
}

/// A professional who takes appointments.
class StaffMember {
  final String id;
  final String name;
  final String? title;
  final String? bio;
  final String? photoUrl;
  final List<String> serviceIds;

  const StaffMember({required this.id, required this.name, this.title, this.bio, this.photoUrl, this.serviceIds = const []});

  factory StaffMember.fromJson(Map<String, dynamic> j) => StaffMember(
        id: j['id'] as String,
        name: (j['name'] ?? '').toString(),
        title: j['title'] as String?,
        bio: j['bio'] as String?,
        photoUrl: j['photo_url'] as String?,
        serviceIds: (j['service_ids'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      );

  bool does(String serviceId) => serviceIds.isEmpty || serviceIds.contains(serviceId);
}

/// A free time for a service.
class Slot {
  final DateTime startsAt;
  final String label;
  const Slot(this.startsAt, this.label);
}
