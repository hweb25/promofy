import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/theme.dart';
import '../../models/ordering.dart';
import '../../services/ordering_service.dart';
import '../../widgets/ordering_ui.dart';
import '../../widgets/soft_ui.dart';
import 'package:promofy/config/i18n.dart';

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
DateFormat get _hm => DateFormat('HH:mm');

void _back(BuildContext context) => context.canPop() ? context.pop() : context.go('/consumer/orders');

Future<void> _call(String phone) => launchUrl(Uri.parse('tel:${phone.replaceAll(RegExp(r'[^0-9+]'), '')}'));

Future<bool> _confirm(BuildContext context, String title, String body, String yes) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('No'))),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
          child: Text(yes),
        ),
      ],
    ),
  );
  return r == true;
}

/// One order, live: the business accepts it, prepares it and hands it over.
class OrderStatusScreen extends StatefulWidget {
  final String orderId;
  final bool justPlaced;
  const OrderStatusScreen({super.key, required this.orderId, this.justPlaced = false});

  @override
  State<OrderStatusScreen> createState() => _OrderStatusScreenState();
}

class _OrderStatusScreenState extends State<OrderStatusScreen> {
  CustomerOrder? _o;
  bool _loading = true;
  bool _cancelling = false;
  RealtimeChannel? _ch;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
    _ch = OrderingService.watch('orders', widget.orderId, (row) {
      if (!mounted) return;
      final next = CustomerOrder.fromJson(row, old: _o);
      if (_o != null && next.status != _o!.status) HapticFeedback.mediumImpact();
      setState(() => _o = next);
    });
    _poll = Timer.periodic(const Duration(seconds: 45), (_) {
      if (_o?.open ?? true) _load();
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    if (_ch != null) OrderingService.unwatch(_ch!);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final o = await OrderingService.order(widget.orderId);
      if (mounted) setState(() {
        _o = o;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel() async {
    if (!await _confirm(context, tr('¿Cancelar tu pedido?'), tr('Solo puedes cancelarlo mientras el negocio no lo acepta.'), tr('Cancelar pedido'))) {
      return;
    }
    setState(() => _cancelling = true);
    final err = await OrderingService.cancelOrder(widget.orderId);
    if (!mounted) return;
    setState(() => _cancelling = false);
    if (err != null) {
      showFlowError(context, err);
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final o = _o;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          FlowTopBar(
            title: o == null ? tr('Tu pedido') : tr('Pedido #{0}', [o.number]),
            subtitle: o?.businessName,
            onBack: () => _back(context),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: Soft.ink))
                : o == null
                    ? Center(
                        child: Text(tr('No encontramos este pedido.'), style: TextStyle(fontFamily: 'Jakarta', fontSize: 15)))
                    : RefreshIndicator(
                        color: Soft.ink,
                        onRefresh: _load,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                          children: _body(o),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  List<Widget> _body(CustomerOrder o) {
    final failed = o.status == 'rejected' || o.status == 'cancelled';
    final steps = <(String, String?)>[
      (tr('Pedido enviado'), _hm.format(o.createdAt)),
      (tr('Preparando'), o.acceptedAt == null ? null : _hm.format(o.acceptedAt!)),
      (o.delivery ? tr('En camino') : tr('Listo para recoger'), o.readyAt == null ? null : _hm.format(o.readyAt!)),
      (o.delivery ? tr('Entregado') : tr('Recogido'), o.completedAt == null ? null : _hm.format(o.completedAt!)),
    ];
    final current = switch (o.status) {
      'pending' => 0,
      'accepted' => 1,
      'ready' => o.delivery ? 1 : 2,
      'on_the_way' => 2,
      'completed' => 4,
      _ => 0,
    };
    final eta = o.eta;
    final headline = switch (o.status) {
      'pending' => widget.justPlaced ? tr('¡Pedido enviado!') : tr('Esperando al negocio'),
      'accepted' => tr('Están preparando tu pedido'),
      'ready' => o.delivery ? tr('Tu pedido está listo y sale en un momento') : tr('¡Listo! Pasa por él'),
      'on_the_way' => tr('Tu pedido va en camino'),
      'completed' => o.delivery ? tr('Pedido entregado') : tr('Pedido recogido'),
      'rejected' => tr('El negocio no pudo aceptar tu pedido'),
      'cancelled' => tr('Pedido cancelado'),
      _ => o.statusLabel,
    };
    final sub = failed
        ? (o.statusNote ?? tr('No se te cobra nada.'))
        : o.status == 'pending'
            ? (o.scheduledFor != null
                ? tr('Programado para {0}. El negocio lo confirma en un momento.', [_cap(DateFormat('EEE d MMM, HH:mm', dateLocale).format(o.scheduledFor!))])
                : tr('El negocio lo confirma en un momento. Te avisamos aquí.'))
            : o.status == 'completed'
                ? tr('¡Buen provecho!')
                : eta != null
                    ? (o.delivery ? tr('Llega como a las {0}', [_hm.format(eta)]) : tr('Listo como a las {0}', [_hm.format(eta)]))
                    : null;

    return [
      Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
        decoration: BoxDecoration(
          color: failed ? const Color(0xFFFFF1F1) : Soft.blueTile,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: failed ? AppTheme.errorColor : Soft.accent, shape: BoxShape.circle),
              child: Icon(
                failed
                    ? Icons.close_rounded
                    : o.status == 'completed'
                        ? Icons.check_rounded
                        : o.delivery
                            ? Icons.delivery_dining_rounded
                            : Icons.shopping_bag_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(headline,
                      style: const TextStyle(
                          fontFamily: 'Jakarta', fontSize: 18, height: 1.25, fontWeight: FontWeight.w700, color: Soft.ink, letterSpacing: -0.3)),
                  if (sub != null) ...[
                    const SizedBox(height: 4),
                    Text(sub, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13.5, height: 1.4, color: Color(0xFF3A3F4B))),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      if (!failed) ...[
        const SizedBox(height: 22),
        StepsTimeline(steps: steps, current: current.clamp(0, 3), failed: false),
        if (o.status == 'completed') const SizedBox(height: 2),
      ],
      const SizedBox(height: 22),
      _BusinessRow(
        name: o.businessName ?? tr('Negocio'),
        logo: o.businessLogo,
        phone: o.businessPhone,
        onOpen: () => context.push('/consumer/business/${o.businessId}'),
      ),
      const SizedBox(height: 18),
      Text(o.modeLabel, style: Soft.section.copyWith(fontSize: 16)),
      const SizedBox(height: 8),
      for (final l in o.items)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              SizedBox(
                width: 30,
                child: Text('${l.qty}×',
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w700, color: Soft.ink)),
              ),
              Expanded(child: Text(l.name, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: Soft.ink))),
              Text(formatMoney(l.total, o.currency),
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: AppTheme.textSecondary)),
            ],
          ),
        ),
      const Divider(height: 22, color: Soft.line),
      MoneyRow(tr('Subtotal'), formatMoney(o.subtotal, o.currency)),
      if (o.discount > 0)
        MoneyRow(o.promotionTitle ?? tr('Promoción'), '−${formatMoney(o.discount, o.currency)}',
            icon: Icons.local_offer_outlined, color: AppTheme.successColor),
      if (o.promotionManual && o.promotionTitle != null)
        MoneyRow(o.promotionTitle!, tr('Al pagar'), icon: Icons.local_offer_outlined),
      if (o.delivery) MoneyRow(tr('Envío'), o.deliveryFee > 0 ? formatMoney(o.deliveryFee, o.currency) : tr('Gratis')),
      MoneyRow(tr('Total'), formatMoney(o.total, o.currency), strong: true),
      const SizedBox(height: 12),
      InfoNote(
        icon: o.paymentMethod == 'cash' ? Icons.payments_outlined : Icons.credit_card_rounded,
        text: [
          tr('Pagas {0} con {1}', [o.delivery ? tr('al recibir') : tr('al recoger'), (paymentLabels[o.paymentMethod] ?? o.paymentMethod).toLowerCase()]),
          if (o.payWith != null && o.payWith! > o.total)
            tr('llevan cambio de {0}', [formatMoney(o.payWith! - o.total, o.currency)]),
        ].join(', ') +
            '.',
      ),
      if (o.delivery && o.address != null) ...[
        const SizedBox(height: 10),
        InfoNote(
          icon: Icons.location_on_outlined,
          text: [o.address!, if (o.addressReference != null) o.addressReference!].join('\n'),
        ),
      ],
      if (o.notes != null) ...[
        const SizedBox(height: 10),
        InfoNote(icon: Icons.sticky_note_2_outlined, text: o.notes!),
      ],
      if (o.cancellable) ...[
        const SizedBox(height: 22),
        Center(
          child: TextButton(
            onPressed: _cancelling ? null : _cancel,
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: Text(_cancelling ? tr('Cancelando…') : tr('Cancelar pedido')),
          ),
        ),
      ],
    ];
  }
}

/// One appointment: when, with whom, where, and its status.
class AppointmentStatusScreen extends StatefulWidget {
  final String appointmentId;
  final bool justBooked;
  const AppointmentStatusScreen({super.key, required this.appointmentId, this.justBooked = false});

  @override
  State<AppointmentStatusScreen> createState() => _AppointmentStatusScreenState();
}

class _AppointmentStatusScreenState extends State<AppointmentStatusScreen> {
  CustomerAppointment? _a;
  bool _loading = true;
  bool _cancelling = false;
  RealtimeChannel? _ch;

  @override
  void initState() {
    super.initState();
    _load();
    _ch = OrderingService.watch('appointments', widget.appointmentId, (row) {
      if (!mounted) return;
      final next = CustomerAppointment.fromJson(row, old: _a);
      if (_a != null && next.status != _a!.status) HapticFeedback.mediumImpact();
      setState(() => _a = next);
    });
  }

  @override
  void dispose() {
    if (_ch != null) OrderingService.unwatch(_ch!);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final a = await OrderingService.appointment(widget.appointmentId);
      if (mounted) setState(() {
        _a = a;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel() async {
    if (!await _confirm(context, tr('¿Cancelar tu cita?'), tr('Avísale al negocio con tiempo si puedes.'), tr('Cancelar cita'))) return;
    setState(() => _cancelling = true);
    final err = await OrderingService.cancelAppointment(widget.appointmentId);
    if (!mounted) return;
    setState(() => _cancelling = false);
    if (err != null) showFlowError(context, err);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final a = _a;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          FlowTopBar(title: tr('Tu cita'), subtitle: a?.businessName, onBack: () => _back(context)),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: Soft.ink))
                : a == null
                    ? Center(child: Text(tr('No encontramos esta cita.'), style: TextStyle(fontFamily: 'Jakarta', fontSize: 15)))
                    : RefreshIndicator(
                        color: Soft.ink,
                        onRefresh: _load,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                          children: _body(a),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  List<Widget> _body(CustomerAppointment a) {
    final failed = const {'declined', 'cancelled', 'no_show'}.contains(a.status);
    final confirmed = a.status == 'confirmed' || a.status == 'completed';
    final tone = failed ? AppTheme.errorColor : confirmed ? AppTheme.successColor : Soft.accent;
    final headline = switch (a.status) {
      'requested' => widget.justBooked ? tr('¡Cita solicitada!') : tr('Esperando confirmación'),
      'confirmed' => widget.justBooked ? tr('¡Cita confirmada!') : tr('Cita confirmada'),
      'completed' => tr('Cita atendida'),
      'no_show' => tr('No asististe a esta cita'),
      'declined' => tr('El negocio no puede atenderte a esa hora'),
      'cancelled' => tr('Cita cancelada'),
      _ => a.statusLabel,
    };
    final sub = switch (a.status) {
      'requested' => tr('El negocio la confirma en un rato. Te avisamos aquí.'),
      'confirmed' => tr('Te esperamos. Llega unos minutos antes.'),
      'declined' => a.statusNote ?? tr('Elige otro horario.'),
      'cancelled' => a.statusNote,
      _ => null,
    };

    return [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(gradient: AppTheme.splashGradient, borderRadius: BorderRadius.circular(24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle, size: 8, color: tone),
                  const SizedBox(width: 6),
                  Text(a.statusLabel,
                      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w700, color: Soft.ink)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(_cap(DateFormat(dpat("EEEE d 'de' MMMM"), dateLocale).format(a.startsAt)),
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white70)),
            Text('${_hm.format(a.startsAt)} – ${_hm.format(a.endsAt)}',
                style: const TextStyle(
                    fontFamily: 'Jakarta', fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -1)),
            const SizedBox(height: 6),
            Text(
              [a.serviceName, if (a.staffName != null) tr('con {0}', [a.staffName])].join(' · '),
              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      Text(headline, style: Soft.section),
      if (sub != null) ...[
        const SizedBox(height: 4),
        Text(sub, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, height: 1.45, color: AppTheme.textSecondary)),
      ],
      const SizedBox(height: 18),
      _BusinessRow(
        name: a.businessName ?? tr('Negocio'),
        logo: a.businessLogo,
        phone: a.businessPhone,
        onOpen: () => context.push('/consumer/business/${a.businessId}'),
      ),
      if (a.businessAddress != null) ...[
        const SizedBox(height: 10),
        Material(
          color: Soft.grey,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => launchUrl(
              Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(a.businessAddress!)}'),
              mode: LaunchMode.externalApplication,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 18, color: Soft.ink),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(a.businessAddress!,
                        style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13.5, height: 1.4, color: Soft.ink)),
                  ),
                  Text(tr('Cómo llegar'),
                      style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700, color: Soft.accent)),
                ],
              ),
            ),
          ),
        ),
      ],
      if (a.price != null) ...[
        const SizedBox(height: 18),
        MoneyRow(a.serviceName, formatMoney(a.price, a.currency)),
        if (a.discount > 0)
          MoneyRow(a.promotionTitle ?? tr('Promoción'), '−${formatMoney(a.discount, a.currency)}',
              icon: Icons.local_offer_outlined, color: AppTheme.successColor),
        MoneyRow(tr('Pagas en el negocio'), formatMoney(a.total ?? a.price, a.currency), strong: true),
      ],
      if (a.notes != null) ...[
        const SizedBox(height: 12),
        InfoNote(icon: Icons.sticky_note_2_outlined, text: a.notes!),
      ],
      if (a.cancellable) ...[
        const SizedBox(height: 22),
        Center(
          child: TextButton(
            onPressed: _cancelling ? null : _cancel,
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: Text(_cancelling ? tr('Cancelando…') : tr('Cancelar cita')),
          ),
        ),
      ],
      if (a.status == 'declined' || a.status == 'cancelled') ...[
        const SizedBox(height: 16),
        Center(
          child: WhitePillButton(
            label: tr('Agendar otra vez'),
            icon: Icons.event_available_rounded,
            onTap: () => context.pushReplacement('/consumer/book/${a.businessId}'),
          ),
        ),
      ],
    ];
  }
}

class _BusinessRow extends StatelessWidget {
  final String name;
  final String? logo;
  final String? phone;
  final VoidCallback onOpen;
  const _BusinessRow({required this.name, this.logo, this.phone, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onOpen,
            child: Row(
              children: [
                LogoAvatar(logo, size: 44, radius: 14),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: Soft.ink)),
                      Text(tr('Ver negocio'), style: TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (phone != null) SoftIconButton(icon: Icons.call_rounded, onTap: () => _call(phone!)),
      ],
    );
  }
}

/// "Mis pedidos y citas": what's on now, then the history.
class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  List<CustomerOrder> _orders = const [];
  List<CustomerAppointment> _apts = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await Future.wait([OrderingService.myOrders(), OrderingService.myAppointments()]);
    if (!mounted) return;
    setState(() {
      _orders = r[0] as List<CustomerOrder>;
      _apts = r[1] as List<CustomerAppointment>;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final openOrders = _orders.where((o) => o.open).toList();
    final upcoming = _apts.where((a) => a.upcoming).toList()..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final past = <(DateTime, Widget)>[
      for (final o in _orders.where((o) => !o.open)) (o.createdAt, _OrderTile(order: o)),
      for (final a in _apts.where((a) => !a.upcoming)) (a.startsAt, _AppointmentTile(apt: a)),
    ]..sort((x, y) => y.$1.compareTo(x.$1));

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          FlowTopBar(title: 'Mis pedidos y citas', onBack: () => context.canPop() ? context.pop() : context.go('/consumer')),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: Soft.ink))
                : RefreshIndicator(
                    color: Soft.ink,
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                      children: [
                        if (openOrders.isEmpty && upcoming.isEmpty && past.isEmpty)
                          Padding(
                            padding: EdgeInsets.only(top: 60),
                            child: Column(
                              children: [
                                Icon(Icons.receipt_long_outlined, size: 44, color: AppTheme.textLight),
                                SizedBox(height: 12),
                                Text(tr('Aún no tienes pedidos ni citas'),
                                    style: TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700, color: Soft.ink)),
                                SizedBox(height: 6),
                                Text(tr('Pide para recoger, a domicilio o agenda una cita desde la página de un negocio.'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontFamily: 'Jakarta', fontSize: 13.5, height: 1.45, color: AppTheme.textSecondary)),
                              ],
                            ),
                          ),
                        if (openOrders.isNotEmpty || upcoming.isNotEmpty) ...[
                          Text(tr('En curso'), style: Soft.section),
                          const SizedBox(height: 8),
                          for (final o in openOrders) _OrderTile(order: o),
                          for (final a in upcoming) _AppointmentTile(apt: a),
                          const SizedBox(height: 18),
                        ],
                        if (past.isNotEmpty) ...[
                          Text(tr('Anteriores'), style: Soft.section),
                          const SizedBox(height: 8),
                          for (final p in past) p.$2,
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  final CustomerOrder order;
  const _OrderTile({required this.order});

  @override
  Widget build(BuildContext context) {
    final o = order;
    return _Tile(
      icon: o.delivery ? Icons.delivery_dining_outlined : Icons.shopping_bag_outlined,
      title: o.businessName ?? tr('Pedido'),
      subtitle: '#${o.number} · ${o.itemCount == 1 ? tr('1 producto') : tr('{0} productos', [o.itemCount])} · ${formatMoney(o.total, o.currency)}',
      status: o.statusLabel,
      live: o.open,
      bad: o.status == 'rejected' || o.status == 'cancelled',
      onTap: () => context.push('/consumer/orders/${o.id}'),
    );
  }
}

class _AppointmentTile extends StatelessWidget {
  final CustomerAppointment apt;
  const _AppointmentTile({required this.apt});

  @override
  Widget build(BuildContext context) {
    final a = apt;
    return _Tile(
      icon: Icons.event_available_outlined,
      title: a.businessName ?? tr('Cita'),
      subtitle: '${a.serviceName} · ${_cap(DateFormat('EEE d MMM, HH:mm', dateLocale).format(a.startsAt))}',
      status: a.statusLabel,
      live: a.upcoming,
      bad: const {'declined', 'cancelled', 'no_show'}.contains(a.status),
      onTap: () => context.push('/consumer/appointments/${a.id}'),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String status;
  final bool live;
  final bool bad;
  final VoidCallback onTap;
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.live,
    required this.bad,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: live ? Soft.blueTile : Soft.grey,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: live ? Soft.accent : Colors.white, shape: BoxShape.circle),
                  child: Icon(icon, size: 21, color: live ? Colors.white : Soft.ink),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: Soft.ink)),
                      Text(subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12.5, color: AppTheme.textSecondary)),
                      const SizedBox(height: 3),
                      Text(status,
                          style: TextStyle(
                              fontFamily: 'Jakarta',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: bad ? AppTheme.errorColor : live ? Soft.accentDeep : AppTheme.textSecondary)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppTheme.textLight),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small banner for the coupons screen when something is on now.
class ActiveOrdersBanner extends StatefulWidget {
  const ActiveOrdersBanner({super.key});

  @override
  State<ActiveOrdersBanner> createState() => _ActiveOrdersBannerState();
}

class _ActiveOrdersBannerState extends State<ActiveOrdersBanner> {
  int _live = 0;
  bool _any = false;

  @override
  void initState() {
    super.initState();
    Future.wait([OrderingService.myOrders(), OrderingService.myAppointments()]).then((r) {
      if (!mounted) return;
      final o = r[0] as List<CustomerOrder>;
      final a = r[1] as List<CustomerAppointment>;
      setState(() {
        _live = o.where((x) => x.open).length + a.where((x) => x.upcoming).length;
        _any = o.isNotEmpty || a.isNotEmpty;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_any) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Material(
        color: _live > 0 ? Soft.ink : Soft.grey,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('/consumer/orders'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(
              children: [
                Icon(Icons.receipt_long_rounded, size: 20, color: _live > 0 ? Colors.white : Soft.ink),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _live > 0 ? tr('Pedidos y citas · {0} en curso', [_live]) : tr('Mis pedidos y citas'),
                    style: TextStyle(
                        fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w700, color: _live > 0 ? Colors.white : Soft.ink),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: _live > 0 ? Colors.white70 : AppTheme.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
