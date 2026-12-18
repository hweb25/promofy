import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../config/theme.dart';
import '../../models/business_page.dart';
import '../../models/ordering.dart';
import '../../models/promotion.dart';
import '../../providers/auth_provider.dart';
import '../../providers/business_page_provider.dart';
import '../../services/location_service.dart';
import '../../services/ordering_service.dart';
import '../../widgets/ordering_ui.dart';
import '../../widgets/soft_ui.dart';
import 'package:promofy/config/i18n.dart';

const _mapTone = ColorFilter.matrix(<double>[
  0.3405, 0.5264, 0.0531, 0, 20,
  0.1565, 0.7104, 0.0531, 0, 20,
  0.1565, 0.5264, 0.2371, 0, 24,
  0, 0, 0, 1, 0,
]);

/// Order from a business's menu, to pick up or delivered by the business.
/// Step 1: the menu with a cart. Step 2: when, where, contact, payment and the
/// totals worked out by the database. The customer pays the business.
class OrderScreen extends ConsumerStatefulWidget {
  final String businessId;
  final String mode;
  final String? promotionId;
  const OrderScreen({super.key, required this.businessId, this.mode = 'pickup', this.promotionId});

  @override
  ConsumerState<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends ConsumerState<OrderScreen> {
  late String _mode = widget.mode == 'delivery' ? 'delivery' : 'pickup';
  late String? _promoId = widget.promotionId;
  final Map<String, int> _cart = {};
  bool _checkout = false;

  OrderQuote? _quote;
  bool _quoting = false;
  Timer? _debounce;
  int _quoteSeq = 0;

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _ref = TextEditingController();
  final _payWith = TextEditingController();
  final _notes = TextEditingController();
  double? _lat, _lng;
  bool _locating = false;
  DateTime? _when; // null = as soon as possible
  bool _later = false;
  String? _payment;
  bool _placing = false;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    final saved = await OrderingService.remembered();
    final profile = ref.read(profileProvider).valueOrNull;
    if (!mounted) return;
    _name.text = saved['name']!.isNotEmpty ? saved['name']! : (profile?['full_name'] as String? ?? '').trim();
    _phone.text = saved['phone']!.isNotEmpty ? saved['phone']! : (profile?['phone'] as String? ?? '').trim();
    _address.text = saved['address']!;
    _ref.text = saved['ref']!;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    for (final c in [_name, _phone, _address, _ref, _payWith, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  int get _count => _cart.values.fold(0, (a, b) => a + b);

  double _localSubtotal(BusinessPage b) {
    var t = 0.0;
    for (final m in b.orderable) {
      t += (m.price ?? 0) * (_cart[m.id] ?? 0);
    }
    return t;
  }

  List<Promotion> _dealsFor(BusinessPage b) =>
      b.deals.where((d) => d.channels.contains(_mode) && d.isCurrentlyActive).toList();

  void _setQty(String id, int q) {
    setState(() {
      if (q <= 0) {
        _cart.remove(id);
      } else {
        _cart[id] = q;
      }
      if (_cart.isEmpty) _checkout = false;
    });
    _requote();
  }

  void _requote() {
    _debounce?.cancel();
    if (!_checkout || _cart.isEmpty) return;
    _debounce = Timer(const Duration(milliseconds: 350), _runQuote);
  }

  Future<void> _runQuote() async {
    final seq = ++_quoteSeq;
    setState(() => _quoting = true);
    final q = await OrderingService.quote(
      businessId: widget.businessId,
      mode: _mode,
      cart: _cart,
      promotionId: _promoId,
      lat: _mode == 'delivery' ? _lat : null,
      lng: _mode == 'delivery' ? _lng : null,
    );
    if (!mounted || seq != _quoteSeq) return;
    setState(() {
      _quote = q;
      _quoting = false;
    });
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    final p = await LocationService().getCurrentPosition();
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (p != null) {
        _lat = p.latitude;
        _lng = p.longitude;
      }
    });
    if (p == null) {
      showFlowError(context, tr('No pudimos obtener tu ubicación. Elígela en el mapa.'));
    }
    _requote();
  }

  Future<void> _pickOnMap(BusinessPage b) async {
    final start = _lat != null ? LatLng(_lat!, _lng!) : (b.lat != null ? LatLng(b.lat!, b.lng!) : const LatLng(19.4326, -99.1332));
    final picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => _LocationPicker(start: start)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _lat = picked.latitude;
      _lng = picked.longitude;
    });
    _requote();
  }

  Future<void> _pickTime(BusinessPage b) async {
    final now = DateTime.now();
    final first = now.add(const Duration(minutes: 30));
    final day = await showDatePicker(
      context: context,
      initialDate: _when ?? first,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 6)),
      helpText: tr('Elige el día'),
    );
    if (day == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when ?? first),
      helpText: tr('Elige la hora'),
    );
    if (t == null || !mounted) return;
    final at = DateTime(day.year, day.month, day.day, t.hour, t.minute);
    if (at.isBefore(now.add(const Duration(minutes: 10)))) {
      showFlowError(context, tr('Elige una hora a partir de dentro de 10 minutos.'));
      return;
    }
    setState(() {
      _when = at;
      _later = true;
    });
  }

  Future<void> _place(BusinessPage b) async {
    final f = b.fulfillment!;
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    if (name.length < 2) return showFlowError(context, tr('Escribe tu nombre'));
    if (_mode == 'delivery') {
      if (phone.length < 7) return showFlowError(context, tr('Escribe tu teléfono para la entrega'));
      if (_address.text.trim().length < 5) return showFlowError(context, tr('Escribe tu dirección (calle, número, colonia)'));
      if (_lat == null) return showFlowError(context, tr('Marca tu ubicación para la entrega'));
    }
    if (_later && _when == null) return showFlowError(context, tr('Elige a qué hora lo quieres'));
    final payment = _payment ?? f.payments.first;
    final payWith = payment == 'cash' ? double.tryParse(_payWith.text.replaceAll(',', '.').trim()) : null;

    setState(() => _placing = true);
    final r = await OrderingService.placeOrder(
      businessId: b.id,
      mode: _mode,
      cart: _cart,
      promotionId: _promoId,
      scheduledFor: _later ? _when : null,
      name: name,
      phone: phone.isEmpty ? null : phone,
      address: _mode == 'delivery' ? _address.text.trim() : null,
      reference: _mode == 'delivery' ? _ref.text.trim() : null,
      lat: _mode == 'delivery' ? _lat : null,
      lng: _mode == 'delivery' ? _lng : null,
      payment: payment,
      payWith: payWith,
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    );
    if (!mounted) return;
    setState(() => _placing = false);
    if (!r.ok) {
      if (r.closed) setState(() => _later = true);
      showFlowError(context, r.error ?? tr('No se pudo hacer el pedido'));
      _requote();
      return;
    }
    HapticFeedback.mediumImpact();
    await OrderingService.remember(
      name: name,
      phone: phone,
      address: _mode == 'delivery' ? _address.text : null,
      ref: _mode == 'delivery' ? _ref.text : null,
    );
    if (!mounted) return;
    context.pushReplacement('/consumer/orders/${r.id}?new=1');
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(businessPageProvider(widget.businessId));
    return PopScope(
      canPop: !_checkout,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _checkout) setState(() => _checkout = false);
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: async.when(
          loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: Soft.ink)),
          error: (e, _) => _Unavailable(
            text: e is BusinessGone ? tr('Este negocio ya no está disponible.') : tr('No pudimos cargar el menú. Revisa tu conexión.'),
            onBack: () => context.pop(),
            onRetry: e is BusinessGone ? null : () => ref.invalidate(businessPageProvider(widget.businessId)),
          ),
          data: (b) {
            if (!b.canOrder) {
              return _Unavailable(
                text: b.fulfillment?.paused == true
                    ? tr('{0} no está recibiendo pedidos en este momento. Inténtalo más tarde.', [b.name])
                    : tr('{0} todavía no recibe pedidos en la app.', [b.name]),
                onBack: () => context.pop(),
              );
            }
            if (_mode == 'delivery' && !b.canDeliver) _mode = 'pickup';
            if (_mode == 'pickup' && !b.canPickup) _mode = 'delivery';
            _payment ??= b.fulfillment!.payments.first;
            return _checkout ? _checkoutView(b) : _menuView(b);
          },
        ),
      ),
    );
  }

  // ── Step 1: the menu ─────────────────────────────────────────────────────

  Widget _modeSwitch(BusinessPage b) => ModeSwitch(
        value: _mode,
        options: [
          ('pickup', tr('Para recoger'), Icons.shopping_bag_outlined),
          ('delivery', tr('A domicilio'), Icons.delivery_dining_outlined),
        ],
        onChanged: (v) {
          setState(() {
            _mode = v;
            final p = b.deals.where((d) => d.id == _promoId).firstOrNull;
            if (p != null && !p.channels.contains(v)) _promoId = null;
          });
          _requote();
        },
      );

  String _modeLine(BusinessPage b) {
    final f = b.fulfillment!;
    final cur = b.currency;
    if (_mode == 'delivery') {
      final fee = f.deliveryFee > 0 ? tr('envío {0}', [formatMoney(f.deliveryFee, cur)]) : tr('envío gratis');
      return tr('Entrega en ~{0} min · {1}', [f.deliveryMinutes, fee]);
    }
    return tr('Listo en ~{0} min', [f.pickupMinutes]);
  }

  Widget _menuView(BusinessPage b) {
    final f = b.fulfillment!;
    final cur = b.currency;
    final open = b.openAt(DateTime.now());
    final promo = b.deals.where((d) => d.id == _promoId).firstOrNull;
    final deals = _dealsFor(b);
    final sections = <(String, List<MenuItem>)>[];
    for (final (s, items) in b.menuSections) {
      final o = items.where((m) => m.orderable).toList();
      if (o.isNotEmpty) sections.add((s, o));
    }
    final subtotal = _localSubtotal(b);

    return Column(
      children: [
        FlowTopBar(title: b.name, subtitle: _modeLine(b), onBack: () => context.pop()),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              if (b.canPickup && b.canDeliver) ...[_modeSwitch(b), const SizedBox(height: 14)],
              if (open == false) ...[
                InfoNote(
                  icon: Icons.schedule_rounded,
                  text: tr('Ahora está cerrado. Arma tu pedido y prográmalo para cuando abra.'),
                ),
                const SizedBox(height: 12),
              ],
              if (_mode == 'delivery' && f.deliveryMinOrder > 0) ...[
                InfoNote(
                  icon: Icons.info_outline_rounded,
                  text: tr('Pedido mínimo a domicilio: {0} · zona de {1} km', [formatMoney(f.deliveryMinOrder, cur), f.radiusKm.toStringAsFixed(f.radiusKm == f.radiusKm.roundToDouble() ? 0 : 1)]),
                ),
                const SizedBox(height: 12),
              ],
              if (promo != null)
                _PromoBanner(promo: promo, onRemove: () => setState(() => _promoId = null))
              else if (deals.isNotEmpty)
                _PromoPicker(deals: deals, onPick: (d) => setState(() => _promoId = d.id)),
              for (final (section, items) in sections) ...[
                const SizedBox(height: 18),
                Text(section.isEmpty ? tr('Menú') : section, style: Soft.section),
                const SizedBox(height: 4),
                for (final m in items)
                  _MenuLine(
                    item: m,
                    price: formatMoney(m.price, cur),
                    qty: _cart[m.id] ?? 0,
                    promo: promo != null && promo.menuItemId == m.id,
                    onChanged: (q) => _setQty(m.id, q),
                  ),
              ],
            ],
          ),
        ),
        BottomCta(
          label: _count == 0 ? tr('Agrega algo a tu pedido') : tr('Ver mi pedido · {0}', [_count]),
          trailing: _count == 0 ? null : formatMoney(subtotal, cur),
          onTap: _count == 0
              ? null
              : () {
                  setState(() => _checkout = true);
                  _runQuote();
                },
        ),
      ],
    );
  }

  // ── Step 2: confirm ──────────────────────────────────────────────────────

  Widget _checkoutView(BusinessPage b) {
    final f = b.fulfillment!;
    final cur = b.currency;
    final q = _quote;
    final deals = _dealsFor(b);
    final byId = {for (final m in b.orderable) m.id: m};
    final total = q?.ok == true ? q!.total : null;
    final df = DateFormat(dpat("EEE d 'de' MMM, HH:mm"), dateLocale);

    return Column(
      children: [
        FlowTopBar(
          title: tr('Tu pedido'),
          subtitle: '${b.name} · ${_mode == 'delivery' ? 'A domicilio' : 'Para recoger'}',
          onBack: () => setState(() => _checkout = false),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              if (b.canPickup && b.canDeliver) ...[_modeSwitch(b), const SizedBox(height: 18)],

              // Items
              for (final e in _cart.entries)
                if (byId[e.key] != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(byId[e.key]!.name,
                                  style: const TextStyle(
                                      fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w600, color: Soft.ink)),
                              Text(formatMoney((byId[e.key]!.price ?? 0) * e.value, cur),
                                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary)),
                            ],
                          ),
                        ),
                        QtyStepper(qty: e.value, onChanged: (v) => _setQty(e.key, v)),
                      ],
                    ),
                  ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _checkout = false),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(tr('Agregar más')),
                  style: TextButton.styleFrom(foregroundColor: Soft.ink, padding: EdgeInsets.zero),
                ),
              ),
              const Divider(height: 28, color: Soft.line),

              // When
              FormLabel(_mode == 'delivery' ? tr('¿Cuándo te lo llevamos?') : tr('¿Cuándo pasas por él?')),
              PillChoice<bool>(
                value: _later,
                options: [
                  (false, tr('Lo antes posible'), Icons.bolt_rounded),
                  (true, _when == null ? tr('Programar') : df.format(_when!), Icons.event_outlined),
                ],
                onChanged: (v) {
                  if (v) {
                    _pickTime(b);
                  } else {
                    setState(() => _later = false);
                  }
                },
              ),
              const SizedBox(height: 6),
              Text(
                _later
                    ? tr('Puedes programar hasta 7 días antes, en el horario del negocio.')
                    : _mode == 'delivery'
                        ? tr('Llega en ~{0} min desde que el negocio lo acepta.', [f.deliveryMinutes])
                        : tr('Listo en ~{0} min desde que el negocio lo acepta.', [f.pickupMinutes]),
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 22),

              // Where
              if (_mode == 'delivery') ...[
                FormLabel(tr('¿A dónde?')),
                TextField(
                  controller: _address,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: 200,
                  decoration: InputDecoration(hintText: tr('Calle, número, colonia'), counterText: ''),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _ref,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: 200,
                  decoration: InputDecoration(hintText: tr('Referencias (portón negro, depto 3…)'), counterText: ''),
                ),
                const SizedBox(height: 10),
                _LocationBox(
                  lat: _lat,
                  lng: _lng,
                  locating: _locating,
                  distanceM: q?.distanceM,
                  onLocate: _locate,
                  onPick: () => _pickOnMap(b),
                ),
                const SizedBox(height: 22),
              ],

              // Contact
              FormLabel(tr('Tus datos')),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                maxLength: 80,
                decoration: InputDecoration(hintText: tr('Tu nombre'), counterText: ''),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                maxLength: 20,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9 +()-]'))],
                decoration: InputDecoration(
                  hintText: _mode == 'delivery' ? tr('Teléfono (para la entrega)') : tr('Teléfono (opcional)'),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 22),

              // Payment
              FormLabel(tr('¿Cómo pagas?'), hint: _mode == 'delivery' ? tr('Al recibir') : tr('Al recoger')),
              PillChoice<String>(
                value: _payment,
                options: [
                  for (final p in f.payments)
                    (
                      p,
                      paymentLabels[p] ?? p,
                      p == 'cash'
                          ? Icons.payments_outlined
                          : p == 'card'
                              ? Icons.credit_card_rounded
                              : Icons.swap_horiz_rounded
                    ),
                ],
                onChanged: (v) => setState(() => _payment = v),
              ),
              if (_payment == 'cash') ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _payWith,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                  decoration: InputDecoration(hintText: tr('¿Con cuánto pagas? (para tu cambio, opcional)')),
                ),
              ],
              const SizedBox(height: 22),

              // Promotion
              if (deals.isNotEmpty) ...[
                FormLabel(tr('Promoción')),
                PillChoice<String?>(
                  value: _promoId,
                  options: [
                    (null, tr('Sin promo'), null),
                    for (final d in deals) (d.id, d.title.length > 28 ? '${d.title.substring(0, 27)}…' : d.title, Icons.local_offer_outlined),
                  ],
                  onChanged: (v) {
                    setState(() => _promoId = v);
                    _requote();
                  },
                ),
                const SizedBox(height: 22),
              ],

              // Notes
              FormLabel(tr('Nota para el negocio'), hint: tr('Opcional')),
              TextField(
                controller: _notes,
                maxLength: 500,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(hintText: tr('Sin cebolla, salsa aparte…'), counterText: ''),
              ),
              const SizedBox(height: 20),

              // Totals
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(color: Soft.grey, borderRadius: BorderRadius.circular(18)),
                child: q == null || (_quoting && q.ok == false)
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(child: CircularProgressIndicator(strokeWidth: 2.4, color: Soft.ink)),
                      )
                    : AnimatedOpacity(
                        opacity: _quoting ? 0.5 : 1,
                        duration: const Duration(milliseconds: 150),
                        child: q.ok
                            ? Column(
                                children: [
                                  MoneyRow(tr('Subtotal'), formatMoney(q.subtotal, q.currency)),
                                  if (q.discount > 0)
                                    MoneyRow(q.promotionTitle ?? tr('Promoción'), '−${formatMoney(q.discount, q.currency)}',
                                        icon: Icons.local_offer_outlined, color: AppTheme.successColor),
                                  if (q.promotionManual && q.promotionTitle != null)
                                    MoneyRow(q.promotionTitle!, tr('Al pagar'), icon: Icons.local_offer_outlined),
                                  if (_mode == 'delivery')
                                    MoneyRow(
                                      tr('Envío'),
                                      q.deliveryFee > 0 ? formatMoney(q.deliveryFee, q.currency) : tr('Gratis'),
                                      struck: q.deliveryFeeWaived > 0 ? formatMoney(q.deliveryFeeWaived, q.currency) : null,
                                    ),
                                  const Divider(height: 16, color: Color(0xFFDDE0E6)),
                                  MoneyRow(tr('Total'), formatMoney(q.total, q.currency), strong: true),
                                ],
                              )
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.error_outline_rounded, size: 19, color: AppTheme.errorColor),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(q.error ?? tr('Revisa tu pedido'),
                                        style: const TextStyle(
                                            fontFamily: 'Jakarta', fontSize: 14, height: 1.4, color: Soft.ink)),
                                  ),
                                  if (q.promotionError)
                                    TextButton(
                                      onPressed: () {
                                        setState(() => _promoId = null);
                                        _requote();
                                      },
                                      child: Text(tr('Quitar promo')),
                                    ),
                                ],
                              ),
                      ),
              ),
            ],
          ),
        ),
        BottomCta(
          label: tr('Hacer pedido'),
          trailing: total == null ? null : formatMoney(total, cur),
          loading: _placing,
          note: _mode == 'delivery'
              ? tr('Pagas al recibir, directo al negocio. Sin comisiones.')
              : tr('Pagas al recoger, directo al negocio. Sin comisiones.'),
          onTap: q == null || _quoting ? null : () => _place(b),
        ),
      ],
    );
  }
}

class _MenuLine extends StatelessWidget {
  final MenuItem item;
  final String price;
  final int qty;
  final bool promo;
  final ValueChanged<int> onChanged;
  const _MenuLine({required this.item, required this.price, required this.qty, required this.promo, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(qty + 1),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (item.imageUrl != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Photo(item.imageUrl, width: 64, height: 64),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name,
                      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w600, color: Soft.ink)),
                  if (item.description != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(item.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, height: 1.35, color: AppTheme.textSecondary)),
                    ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(price,
                          style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w700, color: Soft.ink)),
                      if (promo) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(color: Soft.accent, borderRadius: BorderRadius.circular(999)),
                          child: Text(tr('Con promo'),
                              style: TextStyle(fontFamily: 'Jakarta', fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white)),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            QtyStepper(qty: qty, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class _PromoBanner extends StatelessWidget {
  final Promotion promo;
  final VoidCallback onRemove;
  const _PromoBanner({required this.promo, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final hint = promo.menuItemId != null
        ? tr('Agrega el producto de la promo a tu pedido.')
        : promo.minOrder != null
            ? tr('En pedidos desde \${0}.', [promo.minOrder!.round()])
            : tr('Se aplica al confirmar tu pedido.');
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(color: Soft.blueTile, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: Soft.accent, borderRadius: BorderRadius.circular(8)),
            child: Text(promo.discountLabel,
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(promo.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w700, color: Soft.accentDeep)),
                Text(hint, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: Soft.accentDeep)),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            tooltip: tr('Quitar promo'),
            icon: const Icon(Icons.close_rounded, size: 18, color: Soft.accentDeep),
          ),
        ],
      ),
    );
  }
}

class _PromoPicker extends StatelessWidget {
  final List<Promotion> deals;
  final ValueChanged<Promotion> onPick;
  const _PromoPicker({required this.deals, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('Usa una promo'), style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
        const SizedBox(height: 8),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: deals.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ActionChip(
              onPressed: () => onPick(deals[i]),
              avatar: const Icon(Icons.local_offer_outlined, size: 16, color: Soft.accentDeep),
              label: Text('${deals[i].discountLabel} · ${deals[i].title}', maxLines: 1, overflow: TextOverflow.ellipsis),
              labelStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w600, color: Soft.accentDeep),
              backgroundColor: Soft.blueTile,
              side: BorderSide.none,
              shape: const StadiumBorder(),
            ),
          ),
        ),
      ],
    );
  }
}

class _LocationBox extends StatelessWidget {
  final double? lat;
  final double? lng;
  final bool locating;
  final int? distanceM;
  final VoidCallback onLocate;
  final VoidCallback onPick;
  const _LocationBox({
    required this.lat,
    required this.lng,
    required this.locating,
    required this.distanceM,
    required this.onLocate,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    if (lat == null) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: locating ? null : onLocate,
              icon: locating
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Soft.ink))
                  : const Icon(Icons.my_location_rounded, size: 18),
              label: Text(tr('Usar mi ubicación')),
              style: OutlinedButton.styleFrom(
                foregroundColor: Soft.ink,
                minimumSize: const Size.fromHeight(48),
                side: const BorderSide(color: Soft.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onPick,
              icon: const Icon(Icons.map_outlined, size: 18),
              label: Text(tr('Elegir en el mapa')),
              style: OutlinedButton.styleFrom(
                foregroundColor: Soft.ink,
                minimumSize: const Size.fromHeight(48),
                side: const BorderSide(color: Soft.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      );
    }
    final at = LatLng(lat!, lng!);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 130,
        child: Stack(
          children: [
            IgnorePointer(
              child: FlutterMap(
                key: ValueKey('$lat,$lng'),
                options: MapOptions(
                  initialCenter: at,
                  initialZoom: 16,
                  interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.promofy.app',
                    maxZoom: 19,
                    tileBuilder: (context, tile, _) => ColorFiltered(colorFilter: _mapTone, child: tile),
                  ),
                  MarkerLayer(markers: [
                    Marker(point: at, width: 40, height: 40, alignment: Alignment.topCenter, child: const _Pin()),
                  ]),
                ],
              ),
            ),
            Positioned.fill(child: Material(color: Colors.transparent, child: InkWell(onTap: onPick))),
            Positioned(
              left: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999), boxShadow: Soft.float),
                child: Text(
                  distanceM == null
                      ? tr('Toca para ajustar')
                      : tr('A {0} · toca para ajustar', [distanceM! < 1000 ? '$distanceM m' : '${(distanceM! / 1000).toStringAsFixed(1)} km']),
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w600, color: Soft.ink),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin();

  @override
  Widget build(BuildContext context) {
    return const Icon(Icons.location_on_rounded, size: 40, color: Soft.ink, shadows: [
      Shadow(color: Color(0x40000000), blurRadius: 8, offset: Offset(0, 3)),
    ]);
  }
}

/// Full-screen map: move the map under the pin, then confirm.
class _LocationPicker extends StatefulWidget {
  final LatLng start;
  const _LocationPicker({required this.start});

  @override
  State<_LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<_LocationPicker> {
  late LatLng _center = widget.start;
  final _map = MapController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: widget.start,
              initialZoom: 16.5,
              onPositionChanged: (camera, _) => _center = camera.center,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.promofy.app',
                maxZoom: 19,
                tileBuilder: (context, tile, _) => ColorFiltered(colorFilter: _mapTone, child: tile),
              ),
            ],
          ),
          const IgnorePointer(
            child: Center(
              child: Padding(padding: EdgeInsets.only(bottom: 40), child: _Pin()),
            ),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 16,
            right: 16,
            child: Row(
              children: [
                SoftIconButton(icon: Icons.close_rounded, background: Colors.white, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: Soft.float),
                    child: Text(tr('Mueve el mapa hasta tu puerta'),
                        style: TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600, color: Soft.ink)),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: 8,
            bottom: MediaQuery.of(context).padding.bottom + 92,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              color: Colors.white.withOpacity(0.75),
              child: const Text('© OpenStreetMap', style: TextStyle(fontFamily: 'Jakarta', fontSize: 9.5, color: Color(0xFF4A4F5C))),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: BottomCta(label: tr('Confirmar ubicación'), onTap: () => Navigator.pop(context, _center)),
          ),
        ],
      ),
    );
  }
}

class _Unavailable extends StatelessWidget {
  final String text;
  final VoidCallback onBack;
  final VoidCallback? onRetry;
  const _Unavailable({required this.text, required this.onBack, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FlowTopBar(title: tr('Pedido'), onBack: onBack),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(color: Soft.blueTile, shape: BoxShape.circle),
                    child: const Icon(Icons.storefront_outlined, color: Soft.accentDeep, size: 28),
                  ),
                  const SizedBox(height: 16),
                  Text(text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, height: 1.5, color: Soft.ink)),
                  if (onRetry != null) ...[
                    const SizedBox(height: 16),
                    WhitePillButton(label: tr('Reintentar'), icon: Icons.refresh_rounded, onTap: onRetry),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
