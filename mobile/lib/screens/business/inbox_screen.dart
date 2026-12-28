import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/theme.dart';
import '../../models/business.dart';
import '../../models/ordering.dart';
import '../../providers/business_provider.dart';
import '../../services/inbox_service.dart';
import '../../services/ordering_service.dart';
import '../../widgets/effects.dart';
import '../../widgets/soft_ui.dart';
import 'package:promofy/config/i18n.dart';

/// The owner's inbox: orders to answer and cook, appointments to confirm.
/// New ones arrive live with a sound and a vibration.
class InboxScreen extends ConsumerWidget {
  /// 0 orders, 1 appointments.
  final int initialTab;
  const InboxScreen({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final business = ref.watch(myBusinessProvider);
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: business.when(
        data: (biz) => biz == null
            ? _Empty(
                title: tr('Primero crea tu negocio'),
                text: tr('Cuando tengas tu negocio en Promofy, aquí verás sus pedidos y citas.'),
              )
            : _Inbox(key: ValueKey('${biz.id}-$initialTab'), biz: biz, initialTab: initialTab),
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
        error: (_, __) => _Empty(title: tr('No se pudo cargar tu negocio'), text: tr('Revisa tu internet e inténtalo otra vez.')),
      ),
    );
  }
}

class _Inbox extends StatefulWidget {
  final Business biz;
  final int initialTab;
  const _Inbox({super.key, required this.biz, this.initialTab = 0});

  @override
  State<_Inbox> createState() => _InboxState();
}

class _InboxState extends State<_Inbox> {
  late int _tab = widget.initialTab;
  bool _loading = true;
  String? _error;
  List<CustomerOrder> _orders = const [];
  List<CustomerAppointment> _appts = const [];
  Fulfillment? _ful;
  final Set<String> _busy = {};
  RealtimeChannel? _channel;
  Timer? _tick;
  bool _showDone = false;

  Business get biz => widget.biz;

  @override
  void initState() {
    super.initState();
    _load();
    _channel = InboxService.watch(biz.id, (table, event) {
      if (event == PostgresChangeEvent.insert) {
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
        if (mounted) setState(() => _tab = table == 'orders' ? 0 : 1);
      }
      _load();
    });
    // Waiting times move on by themselves.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    final ch = _channel;
    if (ch != null) InboxService.unwatch(ch);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait([
        InboxService.orders(biz.id),
        InboxService.appointments(biz.id),
        OrderingService.fulfillment(biz.id),
      ]);
      if (!mounted) return;
      setState(() {
        _orders = r[0] as List<CustomerOrder>;
        _appts = r[1] as List<CustomerAppointment>;
        _ful = r[2] as Fulfillment?;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = OrderingService.friendly(e);
        _loading = false;
      });
    }
  }

  Future<void> _run(String id, Future<String?> Function() action, String done) async {
    setState(() => _busy.add(id));
    final err = await action();
    if (!mounted) return;
    setState(() => _busy.remove(id));
    _snack(err ?? done, error: err != null);
    await _load();
  }

  void _snack(String text, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? AppTheme.errorColor : Soft.ink,
      ));
  }

  // ── Orders ──────────────────────────────────────────────────────────────

  Future<void> _accept(CustomerOrder o) async {
    final base = o.delivery ? (_ful?.deliveryMinutes ?? 30) : (_ful?.pickupMinutes ?? 20);
    final minutes = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _MinutesSheet(order: o, initial: base),
    );
    if (minutes == null) return;
    HapticFeedback.mediumImpact();
    await _run(o.id, () => InboxService.setOrder(o.id, 'accepted', minutes: minutes), tr('Pedido #{0} aceptado', [o.number]));
  }

  Future<void> _reject(CustomerOrder o) async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _ReasonSheet(
        title: tr('¿Por qué no puedes tomar el pedido #{0}?', [o.number]),
        reasons: [
          tr('Se nos acabó un producto'),
          tr('Estamos por cerrar'),
          if (o.delivery) tr('La dirección queda fuera de nuestra zona'),
          tr('Tenemos demasiados pedidos'),
        ],
        confirm: tr('Rechazar pedido'),
      ),
    );
    if (reason == null) return;
    await _run(o.id, () => InboxService.setOrder(o.id, 'rejected', note: reason), tr('Pedido #{0} rechazado', [o.number]));
  }

  Future<void> _cancelOrder(CustomerOrder o) async {
    final ok = await _confirm(
      tr('¿Cancelar el pedido #{0}?', [o.number]),
      tr('El cliente verá que lo cancelaste. Llámale si ya pagó o va en camino.'),
      tr('Cancelar pedido'),
    );
    if (ok != true) return;
    await _run(o.id, () => InboxService.setOrder(o.id, 'cancelled'), tr('Pedido #{0} cancelado', [o.number]));
  }

  Future<void> _advance(CustomerOrder o) async {
    final next = _nextStep(o);
    if (next == null) return;
    HapticFeedback.mediumImpact();
    await _run(o.id, () => InboxService.setOrder(o.id, next.$1), next.$3);
  }

  // ── Appointments ────────────────────────────────────────────────────────

  Future<void> _setAppt(CustomerAppointment a, String status, String done) async {
    HapticFeedback.mediumImpact();
    await _run(a.id, () => InboxService.setAppointment(a.id, status), done);
  }

  Future<void> _declineAppt(CustomerAppointment a) async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _ReasonSheet(
        title: tr('¿Por qué no puedes atender esta cita?'),
        reasons: [
          tr('Ya no tenemos ese horario'),
          tr('No hay quien dé ese servicio ese día'),
          tr('Vamos a cerrar ese día'),
        ],
        confirm: tr('No puedo atenderla'),
      ),
    );
    if (reason == null) return;
    await _run(a.id, () => InboxService.setAppointment(a.id, 'declined', note: reason), tr('Le avisamos al cliente'));
  }

  Future<void> _cancelAppt(CustomerAppointment a) async {
    final ok = await _confirm(
      tr('¿Cancelar esta cita?'),
      tr('El cliente verá que la cancelaste. Si puedes, avísale tú también.'),
      tr('Cancelar cita'),
    );
    if (ok != true) return;
    await _run(a.id, () => InboxService.setAppointment(a.id, 'cancelled'), tr('Cita cancelada'));
  }

  Future<bool?> _confirm(String title, String text, String action) => showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Volver'))),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(action, style: const TextStyle(color: AppTheme.errorColor, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );

  Future<void> _settings() async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _SettingsSheet(businessId: biz.id, ful: _ful ?? const Fulfillment()),
    );
    if (changed == true) await _load();
  }

  Future<void> _togglePause(bool paused) async {
    HapticFeedback.selectionClick();
    final err = await InboxService.updateSettings(biz.id, {'orders_paused': paused});
    if (!mounted) return;
    _snack(err ?? (paused ? tr('Pedidos en pausa') : tr('Ya recibes pedidos otra vez')), error: err != null);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final pending = _orders.where((o) => o.status == 'pending').toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final active = _orders.where((o) => const {'accepted', 'ready', 'on_the_way'}.contains(o.status)).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final done = _orders.where((o) => !o.open).toList();
    final requested = _appts.where((a) => a.status == 'requested').toList();
    final agenda = _appts.where((a) => a.status != 'requested' && a.status != 'declined' && a.status != 'cancelled').toList();
    final ordersOn = (_ful?.pickup ?? false) || (_ful?.delivery ?? false);
    final paused = _ful?.paused ?? false;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('Pedidos y citas'), style: Soft.hello.copyWith(fontSize: 34, color: Soft.ink)),
                      Text(biz.name, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
                SoftIconButton(icon: Icons.tune_rounded, onTap: _settings),
              ],
            ),
            const SizedBox(height: 16),
            if (ordersOn && paused) ...[
              _PausedBanner(onResume: () => _togglePause(false)),
              const SizedBox(height: 12),
            ],
            _Tabs(
              index: _tab,
              onChanged: (i) {
                HapticFeedback.selectionClick();
                setState(() => _tab = i);
              },
              ordersWaiting: pending.length,
              apptsWaiting: requested.length,
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 80),
                child: Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
              )
            else if (_error != null)
              _Empty(title: tr('No se pudo cargar la bandeja'), text: _error!, action: tr('Reintentar'), onAction: _load)
            else if (_tab == 0)
              ..._ordersTab(pending, active, done, ordersOn, paused)
            else
              ..._apptsTab(requested, agenda),
          ],
        ),
      ),
    );
  }

  List<Widget> _ordersTab(List<CustomerOrder> pending, List<CustomerOrder> active, List<CustomerOrder> done, bool on, bool paused) {
    if (pending.isEmpty && active.isEmpty && done.isEmpty) {
      return [
        on
            ? _Empty(
                title: paused ? tr('Tus pedidos están en pausa') : tr('Sin pedidos por ahora'),
                text: paused
                    ? tr('Reanúdalos cuando puedas atender otra vez.')
                    : tr('Cuando un cliente pida, sonará tu teléfono y el pedido aparecerá aquí.'),
              )
            : _Empty(
                title: tr('Aún no recibes pedidos'),
                text: tr('Activa pedidos para recoger o a domicilio y tus clientes podrán pedir desde la app.'),
                action: tr('Activar pedidos'),
                onAction: _settings,
              ),
      ];
    }
    return [
      if (pending.isNotEmpty) ...[
        _Section(tr('Nuevos'), pending.length),
        for (final o in pending)
          _Comanda(
            order: o,
            busy: _busy.contains(o.id),
            primary: (tr('Aceptar'), () => _accept(o)),
            secondary: (tr('Rechazar'), () => _reject(o)),
          ),
      ],
      if (active.isNotEmpty) ...[
        _Section(tr('En curso'), active.length),
        for (final o in active)
          _Comanda(
            order: o,
            busy: _busy.contains(o.id),
            primary: _nextStep(o) == null ? null : (_nextStep(o)!.$2, () => _advance(o)),
            tertiary: (tr('Cancelar pedido'), () => _cancelOrder(o)),
          ),
      ],
      if (done.isNotEmpty) ...[
        const SizedBox(height: 8),
        PressableScale(
          haptic: false,
          onTap: () => setState(() => _showDone = !_showDone),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(tr('Terminados hoy ({0})', [done.length]),
                      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: Soft.ink)),
                ),
                Icon(_showDone ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: AppTheme.textSecondary),
              ],
            ),
          ),
        ),
        if (_showDone)
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            child: Column(
              children: [
                for (var i = 0; i < done.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: Soft.line, indent: 16, endIndent: 16),
                  _DoneRow(order: done[i]),
                ],
              ],
            ),
          ),
      ],
    ];
  }

  List<Widget> _apptsTab(List<CustomerAppointment> requested, List<CustomerAppointment> agenda) {
    if (requested.isEmpty && agenda.isEmpty) {
      final on = _ful?.appointments ?? false;
      return [
        on
            ? _Empty(
                title: tr('Sin citas en las próximas dos semanas'),
                text: tr('Cuando un cliente agende, la cita aparecerá aquí para que la confirmes.'),
              )
            : _Empty(
                title: tr('Aún no recibes citas'),
                text: tr('Activa las citas y tus clientes podrán agendar tus servicios desde la app.'),
                action: tr('Activar citas'),
                onAction: _settings,
              ),
      ];
    }
    final byDay = <DateTime, List<CustomerAppointment>>{};
    for (final a in agenda) {
      final d = DateTime(a.startsAt.year, a.startsAt.month, a.startsAt.day);
      (byDay[d] ??= []).add(a);
    }
    return [
      if (requested.isNotEmpty) ...[
        _Section(tr('Por confirmar'), requested.length),
        for (final a in requested)
          _ApptCard(
            appt: a,
            busy: _busy.contains(a.id),
            primary: (tr('Confirmar'), () => _setAppt(a, 'confirmed', tr('Cita confirmada'))),
            secondary: (tr('No puedo'), () => _declineAppt(a)),
          ),
      ],
      for (final e in byDay.entries) ...[
        _Section(_dayLabel(e.key), e.value.length),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: Column(
            children: [
              for (var i = 0; i < e.value.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: Soft.line, indent: 84),
                _AgendaRow(
                  appt: e.value[i],
                  busy: _busy.contains(e.value[i].id),
                  onAttended: () => _setAppt(e.value[i], 'completed', tr('Cita marcada como atendida')),
                  onNoShow: () => _setAppt(e.value[i], 'no_show', tr('Cita marcada como no asistió')),
                  onCancel: () => _cancelAppt(e.value[i]),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    ];
  }
}

/// The next move for an order already accepted: (status, button, message).
(String, String, String)? _nextStep(CustomerOrder o) => switch (o.status) {
      'accepted' when o.delivery => ('on_the_way', tr('Salió a entregar'), tr('Pedido #{0} en camino', [o.number])),
      'accepted' => ('ready', tr('Marcar como listo'), tr('Pedido #{0} listo para recoger', [o.number])),
      'ready' when o.delivery => ('on_the_way', tr('Salió a entregar'), tr('Pedido #{0} en camino', [o.number])),
      'ready' => ('completed', tr('Ya lo recogió'), tr('Pedido #{0} entregado', [o.number])),
      'on_the_way' => ('completed', tr('Entregado'), tr('Pedido #{0} entregado', [o.number])),
      _ => null,
    };

String _ownerStatus(CustomerOrder o) => switch (o.status) {
      'pending' => tr('Nuevo'),
      'accepted' => tr('Preparando'),
      'ready' => tr('Listo'),
      'on_the_way' => tr('En camino'),
      'completed' => o.delivery ? tr('Entregado') : tr('Recogido'),
      'rejected' => tr('Rechazado'),
      'cancelled' => tr('Cancelado'),
      _ => o.status,
    };

String _dayLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final diff = d.difference(today).inDays;
  if (diff == 0) return tr('Hoy');
  if (diff == 1) return tr('Mañana');
  final s = DateFormat('EEEE d MMMM', dateLocale).format(d);
  return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

String _hm(DateTime t) => DateFormat('HH:mm', dateLocale).format(t);

Future<void> _open(String url) async {
  final uri = Uri.parse(url);
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

String _waNumber(String phone) {
  final d = phone.replaceAll(RegExp(r'\D'), '');
  if (d.length == 10) return '52$d';
  return d;
}

// ── Pieces ──────────────────────────────────────────────────────────────────

class _Tabs extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  final int ordersWaiting;
  final int apptsWaiting;
  const _Tabs({required this.index, required this.onChanged, required this.ordersWaiting, required this.apptsWaiting});

  @override
  Widget build(BuildContext context) {
    Widget tab(int i, String label, int n) {
      final on = index == i;
      return Expanded(
        child: Semantics(
          selected: on,
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 44,
              decoration: BoxDecoration(color: on ? Soft.ink : Colors.transparent, borderRadius: BorderRadius.circular(14)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label,
                      style: TextStyle(
                        fontFamily: 'Jakarta',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: on ? Colors.white : AppTheme.textSecondary,
                      )),
                  if (n > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      constraints: const BoxConstraints(minWidth: 22),
                      height: 22,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: Soft.accent, borderRadius: BorderRadius.circular(11)),
                      child: Text('$n',
                          style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [tab(0, tr('Pedidos'), ordersWaiting), tab(1, tr('Citas'), apptsWaiting)]),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final int count;
  const _Section(this.title, this.count);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(title, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 18, fontWeight: FontWeight.w800, color: Soft.ink)),
          const SizedBox(width: 8),
          Text('$count', style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}

/// How long the customer has been waiting, warming up as it grows.
class _Waiting extends StatelessWidget {
  final DateTime since;
  const _Waiting(this.since);

  @override
  Widget build(BuildContext context) {
    final m = DateTime.now().difference(since).inMinutes;
    final (bg, fg) = m >= 10
        ? (const Color(0xFFFDE8E8), const Color(0xFFB42318))
        : m >= 5
            ? (const Color(0xFFFFF4DB), const Color(0xFF8A5200))
            : (Soft.blueTile, Soft.accentDeep);
    final label = m < 1 ? tr('Ahora') : tr('Hace {0} min', [m]);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.schedule_rounded, size: 14, color: fg),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final bool dark;
  const _Chip(this.text, {this.dark = false});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: dark ? Soft.ink : Soft.greyTile, borderRadius: BorderRadius.circular(10)),
        child: Text(text,
            style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w700, color: dark ? Colors.white : Soft.ink)),
      );
}

typedef _Action = (String, VoidCallback);

/// An order as a kitchen ticket: number, what to make, how it is paid, and the one next move.
class _Comanda extends StatelessWidget {
  final CustomerOrder order;
  final bool busy;
  final _Action? primary;
  final _Action? secondary;
  final _Action? tertiary;
  const _Comanda({required this.order, required this.busy, this.primary, this.secondary, this.tertiary});

  @override
  Widget build(BuildContext context) {
    final o = order;
    final pay = paymentLabels[o.paymentMethod] ?? o.paymentMethod;
    final change = o.payWith != null && o.payWith! > o.total ? o.payWith! - o.total : null;
    const body = TextStyle(fontFamily: 'Jakarta', fontSize: 15, color: Soft.ink, height: 1.35);
    const soft = TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary, height: 1.35);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: busy ? 0.5 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: Soft.float),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text('#${o.number}',
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 30, fontWeight: FontWeight.w800, color: Soft.ink, height: 1)),
                const SizedBox(width: 10),
                _Chip(o.modeLabel, dark: o.delivery),
                const Spacer(),
                if (o.status == 'pending') _Waiting(o.createdAt) else _Chip(_ownerStatus(o)),
              ],
            ),
            const SizedBox(height: 10),
            Text(o.customerName ?? tr('Cliente'), style: body.copyWith(fontWeight: FontWeight.w700)),
            if (o.scheduledFor != null)
              Text(tr('Lo quiere para las {0}', [_hm(o.scheduledFor!)]), style: soft.copyWith(color: Soft.accentDeep, fontWeight: FontWeight.w600))
            else if (o.eta != null && o.open && o.status != 'pending')
              Text(tr('Prometido para las {0}', [_hm(o.eta!)]), style: soft),
            const SizedBox(height: 12),
            for (final l in o.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 34, child: Text('${l.qty}×', style: body.copyWith(fontWeight: FontWeight.w800))),
                    Expanded(child: Text(l.name, style: body)),
                    Text(formatMoney(l.total, o.currency), style: body),
                  ],
                ),
              ),
            if (o.notes != null && o.notes!.trim().isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFFFF4DB), borderRadius: BorderRadius.circular(12)),
                child: Text(o.notes!, style: body.copyWith(fontSize: 14)),
              ),
            const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, color: Soft.line)),
            if (o.discount > 0)
              Row(children: [
                Expanded(child: Text(o.promotionTitle ?? tr('Descuento'), style: soft)),
                Text('-${formatMoney(o.discount, o.currency)}', style: soft),
              ]),
            if (o.deliveryFee > 0)
              Row(children: [
                Expanded(child: Text(tr('Envío'), style: soft)),
                Text(formatMoney(o.deliveryFee, o.currency), style: soft),
              ]),
            Row(
              children: [
                Expanded(
                  child: Text(
                    change != null ? tr('{0}: paga con {1}, cambio {2}', [pay, formatMoney(o.payWith, o.currency), formatMoney(change, o.currency)]) : pay,
                    style: soft,
                  ),
                ),
                Text(formatMoney(o.total, o.currency),
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w800, color: Soft.ink)),
              ],
            ),
            if (o.promotionManual && o.promotionTitle != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(tr('Aplica la promoción "{0}" al cobrar.', [o.promotionTitle!]),
                    style: soft.copyWith(color: Soft.accentDeep, fontWeight: FontWeight.w600)),
              ),
            if (o.delivery && o.address != null) ...[
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.place_outlined, size: 18, color: AppTheme.textSecondary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      [o.address, o.addressReference].whereType<String>().where((s) => s.trim().isNotEmpty).join('. '),
                      style: body.copyWith(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (o.customerPhone != null && o.customerPhone!.isNotEmpty) ...[
                  _SmallLink(Icons.call_outlined, tr('Llamar'), () => _open('tel:${o.customerPhone}')),
                  _SmallLink(Icons.chat_bubble_outline_rounded, 'WhatsApp', () => _open('https://wa.me/${_waNumber(o.customerPhone!)}')),
                ],
                if (o.delivery && o.address != null)
                  _SmallLink(Icons.map_outlined, tr('Mapa'),
                      () => _open('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(o.address!)}')),
              ],
            ),
            if (primary != null || secondary != null) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  if (secondary != null) ...[
                    Expanded(child: _Button(label: secondary!.$1, onTap: busy ? null : secondary!.$2)),
                    const SizedBox(width: 10),
                  ],
                  if (primary != null) Expanded(flex: 2, child: _Button(label: primary!.$1, dark: true, onTap: busy ? null : primary!.$2)),
                ],
              ),
            ],
            if (tertiary != null)
              Center(
                child: TextButton(
                  onPressed: busy ? null : tertiary!.$2,
                  child: Text(tertiary!.$1, style: const TextStyle(fontFamily: 'Jakarta', color: AppTheme.textSecondary)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SmallLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _SmallLink(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) => PressableScale(
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: Soft.greyTile, borderRadius: BorderRadius.circular(20)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 16, color: Soft.ink),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w600, color: Soft.ink)),
          ]),
        ),
      );
}

class _Button extends StatelessWidget {
  final String label;
  final bool dark;
  final bool danger;
  final VoidCallback? onTap;
  const _Button({required this.label, this.dark = false, this.danger = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final bg = danger ? AppTheme.errorColor : (dark ? Soft.ink : Colors.white);
    final fg = dark || danger ? Colors.white : Soft.ink;
    return PressableScale(
      onTap: onTap,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: onTap == null ? bg.withValues(alpha: 0.5) : bg,
          borderRadius: BorderRadius.circular(16),
          border: dark || danger ? null : Border.all(color: Soft.line, width: 1.5),
        ),
        child: Text(label, style: TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700, color: fg)),
      ),
    );
  }
}

class _DoneRow extends StatelessWidget {
  final CustomerOrder order;
  const _DoneRow({required this.order});

  @override
  Widget build(BuildContext context) {
    final o = order;
    final bad = o.status == 'rejected' || o.status == 'cancelled';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text('#${o.number}', style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w800, color: Soft.ink)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(o.customerName ?? tr('Cliente'), style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: Soft.ink)),
                Text('${_ownerStatus(o)}, ${_hm(o.completedAt ?? o.createdAt)}',
                    style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: bad ? AppTheme.errorColor : AppTheme.textSecondary)),
              ],
            ),
          ),
          Text(formatMoney(o.total, o.currency),
              style: TextStyle(
                fontFamily: 'Jakarta',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: bad ? AppTheme.textLight : Soft.ink,
                decoration: bad ? TextDecoration.lineThrough : null,
              )),
        ],
      ),
    );
  }
}

class _ApptCard extends StatelessWidget {
  final CustomerAppointment appt;
  final bool busy;
  final _Action primary;
  final _Action secondary;
  const _ApptCard({required this.appt, required this.busy, required this.primary, required this.secondary});

  @override
  Widget build(BuildContext context) {
    final a = appt;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: busy ? 0.5 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: Soft.float),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${_dayLabel(DateTime(a.startsAt.year, a.startsAt.month, a.startsAt.day))}, ${_hm(a.startsAt)}',
                      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w800, color: Soft.ink)),
                ),
                _Waiting(a.createdAt),
              ],
            ),
            const SizedBox(height: 8),
            Text(a.serviceName, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700, color: Soft.ink)),
            Text(
              [
                a.customerName ?? tr('Cliente'),
                tr('{0} min', [a.durationMinutes]),
                if (a.staffName != null) tr('con {0}', [a.staffName!]),
                if (a.total != null) formatMoney(a.total, a.currency),
              ].join(', '),
              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: AppTheme.textSecondary),
            ),
            if (a.notes != null && a.notes!.trim().isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFFFF4DB), borderRadius: BorderRadius.circular(12)),
                child: Text(a.notes!, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: Soft.ink)),
              ),
            if (a.customerPhone != null && a.customerPhone!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 8, children: [
                _SmallLink(Icons.call_outlined, tr('Llamar'), () => _open('tel:${a.customerPhone}')),
                _SmallLink(Icons.chat_bubble_outline_rounded, 'WhatsApp', () => _open('https://wa.me/${_waNumber(a.customerPhone!)}')),
              ]),
            ],
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: _Button(label: secondary.$1, onTap: busy ? null : secondary.$2)),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: _Button(label: primary.$1, dark: true, onTap: busy ? null : primary.$2)),
            ]),
          ],
        ),
      ),
    );
  }
}

class _AgendaRow extends StatelessWidget {
  final CustomerAppointment appt;
  final bool busy;
  final VoidCallback onAttended;
  final VoidCallback onNoShow;
  final VoidCallback onCancel;
  const _AgendaRow({required this.appt, required this.busy, required this.onAttended, required this.onNoShow, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final a = appt;
    final started = a.startsAt.isBefore(DateTime.now());
    final closed = a.status == 'completed' || a.status == 'no_show';
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: busy ? 0.5 : (closed ? 0.6 : 1),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 56,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_hm(a.startsAt), style: const TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w800, color: Soft.ink)),
                  Text(_hm(a.endsAt), style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textSecondary)),
                ],
              ),
            ),
            Container(
              width: 3,
              height: 40,
              margin: const EdgeInsets.only(right: 12, top: 2),
              decoration: BoxDecoration(
                color: closed ? Soft.line : Soft.accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.serviceName, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: Soft.ink)),
                  Text(
                    [a.customerName ?? tr('Cliente'), if (a.staffName != null) tr('con {0}', [a.staffName!])].join(', '),
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary),
                  ),
                  if (closed)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(a.status == 'completed' ? tr('Atendida') : tr('No asistió'),
                          style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textSecondary)),
                    )
                  else if (started)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Row(children: [
                        Expanded(child: _MiniButton(tr('No vino'), busy ? null : onNoShow)),
                        const SizedBox(width: 8),
                        Expanded(child: _MiniButton(tr('Asistió'), busy ? null : onAttended, dark: true)),
                      ]),
                    ),
                ],
              ),
            ),
            if (!closed && !started)
              IconButton(
                tooltip: tr('Cancelar cita'),
                onPressed: busy ? null : onCancel,
                icon: const Icon(Icons.more_horiz_rounded, color: AppTheme.textSecondary),
              ),
          ],
        ),
      ),
    );
  }
}

class _MiniButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool dark;
  const _MiniButton(this.label, this.onTap, {this.dark = false});

  @override
  Widget build(BuildContext context) => PressableScale(
        onTap: onTap,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: dark ? Soft.ink : Soft.greyTile,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(label,
              style: TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w700, color: dark ? Colors.white : Soft.ink)),
        ),
      );
}

class _PausedBanner extends StatelessWidget {
  final VoidCallback onResume;
  const _PausedBanner({required this.onResume});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        decoration: BoxDecoration(color: const Color(0xFFFFF4DB), borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          const Icon(Icons.pause_circle_outline_rounded, color: Color(0xFF8A5200)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(tr('Pedidos en pausa. Tus clientes no pueden pedir ahora.'),
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF8A5200))),
          ),
          TextButton(
            onPressed: onResume,
            child: Text(tr('Reanudar'), style: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w800, color: Soft.ink)),
          ),
        ]),
      );
}

class _Empty extends StatelessWidget {
  final String title;
  final String text;
  final String? action;
  final VoidCallback? onAction;
  const _Empty({required this.title, required this.text, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 56, 24, 24),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(color: Soft.blueTile, shape: BoxShape.circle),
              child: const Icon(Icons.receipt_long_rounded, color: Soft.accentDeep, size: 32),
            ),
            const SizedBox(height: 20),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 18, fontWeight: FontWeight.w800, color: Soft.ink)),
            const SizedBox(height: 8),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: AppTheme.textSecondary, height: 1.45)),
            if (action != null && onAction != null) ...[
              const SizedBox(height: 24),
              SizedBox(width: 220, child: _Button(label: action!, dark: true, onTap: onAction)),
            ],
          ],
        ),
      );
}

// ── Sheets ──────────────────────────────────────────────────────────────────

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: 40,
          height: 4,
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(color: Soft.line, borderRadius: BorderRadius.circular(2)),
        ),
      );
}

class _MinutesSheet extends StatefulWidget {
  final CustomerOrder order;
  final int initial;
  const _MinutesSheet({required this.order, required this.initial});

  @override
  State<_MinutesSheet> createState() => _MinutesSheetState();
}

class _MinutesSheetState extends State<_MinutesSheet> {
  late int _m = widget.initial;

  @override
  Widget build(BuildContext context) {
    final options = {10, 15, 20, 30, 45, 60, widget.initial}.toList()..sort();
    final ready = DateTime.now().add(Duration(minutes: _m));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SheetHandle(),
            Text(
              widget.order.delivery ? tr('¿En cuánto llega el pedido #{0}?', [widget.order.number]) : tr('¿En cuánto estará listo el pedido #{0}?', [widget.order.number]),
              style: const TextStyle(fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w800, color: Soft.ink),
            ),
            const SizedBox(height: 6),
            Text(tr('El cliente verá la hora: {0}', [_hm(ready)]),
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: AppTheme.textSecondary)),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in options)
                  ChoiceChip(
                    label: Text(tr('{0} min', [m])),
                    selected: _m == m,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _m = m);
                    },
                    selectedColor: Soft.ink,
                    backgroundColor: Soft.greyTile,
                    showCheckmark: false,
                    side: BorderSide.none,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    labelStyle: TextStyle(
                      fontFamily: 'Jakarta',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _m == m ? Colors.white : Soft.ink,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            _Button(label: tr('Aceptar pedido'), dark: true, onTap: () => Navigator.pop(context, _m)),
          ],
        ),
      ),
    );
  }
}

class _ReasonSheet extends StatefulWidget {
  final String title;
  final List<String> reasons;
  final String confirm;
  const _ReasonSheet({required this.title, required this.reasons, required this.confirm});

  @override
  State<_ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends State<_ReasonSheet> {
  String? _pick;
  final _other = TextEditingController();

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  String? get _reason {
    if (_pick == '_other') {
      final t = _other.text.trim();
      return t.isEmpty ? null : t;
    }
    return _pick;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SheetHandle(),
              Text(widget.title, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w800, color: Soft.ink)),
              const SizedBox(height: 6),
              Text(tr('Se lo diremos al cliente.'), style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: AppTheme.textSecondary)),
              const SizedBox(height: 12),
              RadioGroup<String>(
                groupValue: _pick,
                onChanged: (v) => setState(() => _pick = v),
                child: Column(children: [
                  for (final r in [...widget.reasons, '_other'])
                    RadioListTile<String>(
                      value: r,
                      contentPadding: EdgeInsets.zero,
                      activeColor: Soft.ink,
                      title: Text(r == '_other' ? tr('Otro motivo') : r,
                          style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, color: Soft.ink)),
                    ),
                ]),
              ),
              if (_pick == '_other')
                TextField(
                  controller: _other,
                  autofocus: true,
                  maxLength: 200,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(hintText: tr('Escribe el motivo')),
                ),
              const SizedBox(height: 12),
              _Button(label: widget.confirm, danger: true, onTap: _reason == null ? null : () => Navigator.pop(context, _reason)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Quick settings the owner changes from the phone; the rest stays in the web panel.
class _SettingsSheet extends StatefulWidget {
  final String businessId;
  final Fulfillment ful;
  const _SettingsSheet({required this.businessId, required this.ful});

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late bool _pickup = widget.ful.pickup;
  late bool _delivery = widget.ful.delivery;
  late bool _appts = widget.ful.appointments;
  late bool _paused = widget.ful.paused;
  late bool _auto = widget.ful.autoConfirm;
  late int _pickupMin = widget.ful.pickupMinutes;
  late int _deliveryMin = widget.ful.deliveryMinutes;
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final err = await InboxService.updateSettings(widget.businessId, {
      'offers_pickup': _pickup,
      'offers_delivery': _delivery,
      'offers_appointments': _appts,
      'orders_paused': _paused,
      'auto_confirm_appointments': _auto,
      'pickup_minutes': _pickupMin,
      'delivery_minutes': _deliveryMin,
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: AppTheme.errorColor));
      return;
    }
    Navigator.pop(context, true);
  }

  Widget _switch(String title, String sub, bool v, ValueChanged<bool> on) => SwitchListTile(
        value: v,
        onChanged: (x) {
          HapticFeedback.selectionClick();
          setState(() => on(x));
        },
        contentPadding: EdgeInsets.zero,
        activeThumbColor: Colors.white,
        activeTrackColor: Soft.ink,
        title: Text(title, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: Soft.ink)),
        subtitle: Text(sub, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary)),
      );

  Widget _minutes(String label, int value, ValueChanged<int> on) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: Soft.ink))),
            IconButton(
              onPressed: value > 5 ? () => setState(() => on(value - 5)) : null,
              icon: const Icon(Icons.remove_circle_outline_rounded),
            ),
            SizedBox(
              width: 64,
              child: Text(tr('{0} min', [value]),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: Soft.ink)),
            ),
            IconButton(
              onPressed: value < 180 ? () => setState(() => on(value + 5)) : null,
              icon: const Icon(Icons.add_circle_outline_rounded),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SheetHandle(),
            Text(tr('Ajustes de pedidos y citas'), style: const TextStyle(fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w800, color: Soft.ink)),
            const SizedBox(height: 8),
            _switch(tr('Para recoger'), tr('El cliente pide y pasa por su pedido'), _pickup, (x) => _pickup = x),
            if (_pickup) _minutes(tr('Tiempo de preparación'), _pickupMin, (x) => _pickupMin = x),
            _switch(tr('A domicilio'), tr('Zona, costo de envío y pedido mínimo se ajustan en el panel web'), _delivery, (x) => _delivery = x),
            if (_delivery) _minutes(tr('Tiempo de entrega'), _deliveryMin, (x) => _deliveryMin = x),
            if (_pickup || _delivery) _switch(tr('Pausar pedidos'), tr('Úsalo si hay mucha gente o vas a cerrar'), _paused, (x) => _paused = x),
            const Divider(height: 24, color: Soft.line),
            _switch(tr('Citas'), tr('Los servicios y horarios salen de tu menú y tu horario'), _appts, (x) => _appts = x),
            if (_appts) _switch(tr('Confirmar citas automáticamente'), tr('Las citas quedan confirmadas sin que las revises'), _auto, (x) => _auto = x),
            const SizedBox(height: 16),
            _Button(label: _saving ? tr('Guardando…') : tr('Guardar cambios'), dark: true, onTap: _saving ? null : _save),
          ],
        ),
      ),
    );
  }
}
