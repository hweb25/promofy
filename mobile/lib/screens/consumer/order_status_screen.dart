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
import '../../widgets/effects.dart';
import '../../widgets/ordering_ui.dart';
import '../../widgets/soft_ui.dart';
import 'package:promofy/config/i18n.dart';

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
DateFormat get _hm => DateFormat('HH:mm');

void _back(BuildContext context) => context.canPop() ? context.pop() : context.go('/consumer/orders');

Future<void> _call(String phone) => launchUrl(Uri.parse('tel:${phone.replaceAll(RegExp(r'[^0-9+]'), '')}'));

Future<void> _whatsapp(String phone) {
  var d = phone.replaceAll(RegExp(r'\D'), '');
  if (d.length == 10) d = '52$d';
  return launchUrl(Uri.parse('https://wa.me/$d'), mode: LaunchMode.externalApplication);
}

Future<void> _directions(String address) => launchUrl(
      Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}'),
      mode: LaunchMode.externalApplication,
    );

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

const _ink = TextStyle(fontFamily: 'Jakarta', color: Soft.ink);
const _soft = TextStyle(fontFamily: 'Jakarta', color: AppTheme.textSecondary);
const _danger = Color(0xFFB42318);
const _dangerTile = Color(0xFFFDECEC);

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
  Timer? _tick;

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
    // "En 12 min" counts down by itself.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && (_o?.open ?? false)) setState(() {});
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _tick?.cancel();
    if (_ch != null) OrderingService.unwatch(_ch!);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final o = await OrderingService.order(widget.orderId);
      if (mounted) {
        setState(() {
          _o = o;
          _loading = false;
        });
      }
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
    if (err != null) showFlowError(context, err);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final o = _o;
    final bottom = o == null ? null : _bottomAction(o);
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
                    ? Center(child: Text(tr('No encontramos este pedido.'), style: _ink.copyWith(fontSize: 15)))
                    : RefreshIndicator(
                        color: Soft.ink,
                        onRefresh: _load,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                          children: _body(o),
                        ),
                      ),
          ),
          if (bottom != null) bottom,
        ],
      ),
    );
  }

  /// The one thing to do next, in the thumb zone.
  Widget? _bottomAction(CustomerOrder o) {
    if (o.cancellable) {
      return _BottomBar(
        label: _cancelling ? tr('Cancelando…') : tr('Cancelar pedido'),
        onTap: _cancelling ? null : _cancel,
        tone: _BarTone.quiet,
      );
    }
    if (o.status == 'ready' && !o.delivery && o.businessAddress != null) {
      return _BottomBar(label: tr('Cómo llegar'), icon: Icons.near_me_rounded, onTap: () => _directions(o.businessAddress!));
    }
    if (o.status == 'completed') {
      return _BottomBar(
        label: tr('Pedir de nuevo'),
        icon: Icons.replay_rounded,
        onTap: () => context.push('/consumer/order/${o.businessId}'),
      );
    }
    if (o.status == 'rejected' || o.status == 'cancelled') {
      return _BottomBar(label: tr('Ver el negocio'), onTap: () => context.push('/consumer/business/${o.businessId}'));
    }
    return null;
  }

  List<Widget> _body(CustomerOrder o) {
    final failed = o.status == 'rejected' || o.status == 'cancelled';
    final steps = [
      tr('Enviado'),
      tr('Preparando'),
      o.delivery ? tr('En camino') : tr('Listo'),
      o.delivery ? tr('Entregado') : tr('Recogido'),
    ];
    final current = switch (o.status) {
      'pending' => 0,
      'accepted' => 1,
      'ready' => o.delivery ? 1 : 2,
      'on_the_way' => 2,
      'completed' => 4,
      _ => 0,
    };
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
            : null;
    final showEta = o.eta != null && const {'accepted', 'on_the_way'}.contains(o.status) ||
        (o.eta != null && o.status == 'ready' && o.delivery);

    return [
      if (failed)
        _FailedCard(headline: headline, reason: sub!)
      else ...[
        _LiveLabel(live: o.open, text: o.open ? tr('En vivo') : tr('Terminado')),
        const SizedBox(height: 8),
        Text(headline, style: _ink.copyWith(fontSize: 26, height: 1.2, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
        if (sub != null) ...[
          const SizedBox(height: 8),
          Text(sub, style: _soft.copyWith(fontSize: 15, height: 1.45)),
        ],
        if (showEta) ...[
          const SizedBox(height: 16),
          _EtaBlock(at: o.eta!, label: o.delivery ? tr('Llega como a las') : tr('Listo como a las')),
        ],
        const SizedBox(height: 24),
        _SegmentBar(count: steps.length, current: current),
        const SizedBox(height: 12),
        _StepLabels(steps: steps, current: current),
        if (o.status == 'ready' && !o.delivery) ...[
          const SizedBox(height: 24),
          _PickupTicket(number: o.number, business: o.businessName ?? tr('el negocio')),
        ],
        if (o.status == 'completed') ...[
          const SizedBox(height: 24),
          _DoneCard(
            title: tr('¡Buen provecho!'),
            text: tr('Pagaste {0}. Gracias por pedir directo a {1}.', [formatMoney(o.total, o.currency), o.businessName ?? tr('el negocio')]),
          ),
        ],
      ],
      const SizedBox(height: 24),
      _BusinessCard(
        name: o.businessName ?? tr('Negocio'),
        logo: o.businessLogo,
        phone: o.businessPhone,
        address: o.delivery ? null : o.businessAddress,
        onOpen: () => context.push('/consumer/business/${o.businessId}'),
      ),
      const SizedBox(height: 16),
      _Receipt(order: o),
    ];
  }
}

// ── Shared pieces ───────────────────────────────────────────────────────────

/// A small "live" label with a pulsing dot while the order is open.
class _LiveLabel extends StatefulWidget {
  final bool live;
  final String text;
  const _LiveLabel({required this.live, required this.text});

  @override
  State<_LiveLabel> createState() => _LiveLabelState();
}

class _LiveLabelState extends State<_LiveLabel> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (widget.live && !still) {
      if (!_c.isAnimating) _c.repeat(reverse: true);
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.live ? Soft.accent : AppTheme.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FadeTransition(
          opacity: widget.live ? Tween(begin: 0.35, end: 1.0).animate(_c) : const AlwaysStoppedAnimation(1),
          child: Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        ),
        const SizedBox(width: 8),
        Text(widget.text, style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700, color: color)),
      ],
    );
  }
}

/// The promised time in big numbers, and how long that is from now.
class _EtaBlock extends StatelessWidget {
  final DateTime at;
  final String label;
  const _EtaBlock({required this.at, required this.label});

  @override
  Widget build(BuildContext context) {
    final mins = at.difference(DateTime.now()).inMinutes;
    final left = mins <= 0 ? tr('en cualquier momento') : mins == 1 ? tr('en 1 min') : tr('en {0} min', [mins]);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(color: Soft.blueTile, borderRadius: BorderRadius.circular(24)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w600, color: Soft.accentDeep)),
                Text(
                  _hm.format(at),
                  style: const TextStyle(
                    fontFamily: 'Jakarta',
                    fontSize: 44,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: Soft.ink,
                    letterSpacing: -1.5,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Text(left, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w700, color: Soft.ink)),
          ),
        ],
      ),
    );
  }
}

/// Steps as one bar: done in ink, the current one breathing in blue.
class _SegmentBar extends StatefulWidget {
  final int count;
  final int current; // == count when everything is done
  const _SegmentBar({required this.count, required this.current});

  @override
  State<_SegmentBar> createState() => _SegmentBarState();
}

class _SegmentBarState extends State<_SegmentBar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.current < widget.count && !MediaQuery.disableAnimationsOf(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: tr('Paso {0} de {1}', [(widget.current + 1).clamp(1, widget.count), widget.count]),
      child: Row(
        children: [
          for (var i = 0; i < widget.count; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 6,
                  child: i < widget.current
                      ? const ColoredBox(color: Soft.ink)
                      : i == widget.current
                          ? AnimatedBuilder(
                              animation: _c,
                              builder: (_, __) => LinearProgressIndicator(
                                value: _c.isAnimating ? _c.value : 0.5,
                                backgroundColor: Soft.blueTile,
                                color: Soft.accent,
                              ),
                            )
                          : const ColoredBox(color: Soft.line),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepLabels extends StatelessWidget {
  final List<String> steps;
  final int current;
  const _StepLabels({required this.steps, required this.current});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Text(
              steps[i],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Jakarta',
                fontSize: 12,
                fontWeight: i == current ? FontWeight.w800 : FontWeight.w500,
                color: i < current ? Soft.ink : i == current ? Soft.accentDeep : AppTheme.textLight,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Pickup ready: the number to say at the counter, big enough to show.
class _PickupTicket extends StatelessWidget {
  final int number;
  final String business;
  const _PickupTicket({required this.number, required this.business});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0.92, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      builder: (_, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        decoration: BoxDecoration(color: Soft.ink, borderRadius: BorderRadius.circular(28), boxShadow: Soft.brandGlow),
        child: Column(
          children: [
            Text(tr('Dile este número en caja'),
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white70)),
            const SizedBox(height: 4),
            Text('#$number',
                style: const TextStyle(
                  fontFamily: 'Jakarta',
                  fontSize: 72,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -2,
                  fontFeatures: [FontFeature.tabularFigures()],
                )),
            const SizedBox(height: 4),
            Text(tr('Te espera en {0}', [business]),
                textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

class _DoneCard extends StatelessWidget {
  final String title;
  final String text;
  const _DoneCard({required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: const Color(0xFFE8F7EE), borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(color: AppTheme.successColor, shape: BoxShape.circle),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _ink.copyWith(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(text, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, height: 1.4, color: Color(0xFF1E5B36))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FailedCard extends StatelessWidget {
  final String headline;
  final String reason;
  const _FailedCard({required this.headline, required this.reason});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: _dangerTile, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(color: _danger, shape: BoxShape.circle),
            child: const Icon(Icons.close_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 16),
          Text(headline, style: _ink.copyWith(fontSize: 22, height: 1.25, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
          const SizedBox(height: 8),
          Text(reason, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, height: 1.45, color: _danger)),
        ],
      ),
    );
  }
}

/// Who is making it, with the ways to reach them one tap away.
class _BusinessCard extends StatelessWidget {
  final String name;
  final String? logo;
  final String? phone;
  final String? address;
  final VoidCallback onOpen;
  const _BusinessCard({required this.name, this.logo, this.phone, this.address, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final actions = <(IconData, String, VoidCallback)>[
      if (phone != null && phone!.trim().isNotEmpty) ...[
        (Icons.call_rounded, tr('Llamar'), () => _call(phone!)),
        (Icons.chat_bubble_outline_rounded, 'WhatsApp', () => _whatsapp(phone!)),
      ],
      if (address != null) (Icons.map_outlined, tr('Mapa'), () => _directions(address!)),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Soft.grey, borderRadius: BorderRadius.circular(24)),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onOpen,
            child: Row(
              children: [
                LogoAvatar(logo, size: 48, radius: 16),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: _ink.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
                      if (address != null)
                        Text(address!, maxLines: 1, overflow: TextOverflow.ellipsis, style: _soft.copyWith(fontSize: 13))
                      else
                        Text(tr('Ver negocio'), style: _soft.copyWith(fontSize: 13)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppTheme.textLight),
              ],
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: PressableScale(
                      onTap: actions[i].$3,
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(actions[i].$1, size: 18, color: Soft.ink),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(actions[i].$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _ink.copyWith(fontSize: 13, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// What was ordered and how it's paid; folds away once the order is moving.
class _Receipt extends StatefulWidget {
  final CustomerOrder order;
  const _Receipt({required this.order});

  @override
  State<_Receipt> createState() => _ReceiptState();
}

class _ReceiptState extends State<_Receipt> {
  late bool _open = widget.order.items.length <= 3 || widget.order.status == 'pending';

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final count = o.itemCount == 1 ? tr('1 producto') : tr('{0} productos', [o.itemCount]);
    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), border: Border.all(color: Soft.line)),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('Tu pedido'), style: _ink.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
                        Text('${o.modeLabel}, $count', style: _soft.copyWith(fontSize: 13)),
                      ],
                    ),
                  ),
                  Text(formatMoney(o.total, o.currency), style: _ink.copyWith(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(Icons.expand_more_rounded, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Divider(height: 1, color: Soft.line),
                        const SizedBox(height: 12),
                        for (final l in o.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                SizedBox(width: 32, child: Text('${l.qty}×', style: _ink.copyWith(fontSize: 14, fontWeight: FontWeight.w700))),
                                Expanded(child: Text(l.name, style: _ink.copyWith(fontSize: 14))),
                                Text(formatMoney(l.total, o.currency), style: _soft.copyWith(fontSize: 14)),
                              ],
                            ),
                          ),
                        const SizedBox(height: 8),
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
                          text: '${[
                            tr('Pagas {0} con {1}', [
                              o.delivery ? tr('al recibir') : tr('al recoger'),
                              (paymentLabels[o.paymentMethod] ?? o.paymentMethod).toLowerCase()
                            ]),
                            if (o.payWith != null && o.payWith! > o.total) tr('llevan cambio de {0}', [formatMoney(o.payWith! - o.total, o.currency)]),
                          ].join(', ')}.',
                        ),
                        if (o.delivery && o.address != null) ...[
                          const SizedBox(height: 8),
                          InfoNote(
                            icon: Icons.location_on_outlined,
                            text: [o.address!, if (o.addressReference != null) o.addressReference!].join('\n'),
                          ),
                        ],
                        if (o.notes != null) ...[
                          const SizedBox(height: 8),
                          InfoNote(icon: Icons.sticky_note_2_outlined, text: o.notes!),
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

enum _BarTone { primary, quiet }

/// The screen's one next step, pinned in the thumb zone.
class _BottomBar extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final _BarTone tone;
  const _BottomBar({required this.label, this.icon, this.onTap, this.tone = _BarTone.primary});

  @override
  Widget build(BuildContext context) {
    final quiet = tone == _BarTone.quiet;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Soft.line))),
      child: PressableScale(
        onTap: onTap,
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: quiet ? Colors.white : Soft.ink,
            borderRadius: BorderRadius.circular(18),
            border: quiet ? Border.all(color: Soft.line, width: 1.5) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: quiet ? _danger : Colors.white),
                const SizedBox(width: 8),
              ],
              Text(label,
                  style: TextStyle(
                    fontFamily: 'Jakarta',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: onTap == null ? AppTheme.textLight : (quiet ? _danger : Colors.white),
                  )),
            ],
          ),
        ),
      ),
    );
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
      if (mounted) {
        setState(() {
          _a = a;
          _loading = false;
        });
      }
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

  Widget? _bottomAction(CustomerAppointment a) {
    if (a.status == 'declined' || a.status == 'cancelled' || a.status == 'no_show') {
      return _BottomBar(
        label: tr('Agendar otra vez'),
        icon: Icons.event_available_rounded,
        onTap: () => context.pushReplacement('/consumer/book/${a.businessId}'),
      );
    }
    if (a.status == 'completed') {
      return _BottomBar(
        label: tr('Agendar otra vez'),
        icon: Icons.event_available_rounded,
        onTap: () => context.push('/consumer/book/${a.businessId}'),
      );
    }
    if (a.cancellable) {
      return _BottomBar(
        label: _cancelling ? tr('Cancelando…') : tr('Cancelar cita'),
        onTap: _cancelling ? null : _cancel,
        tone: _BarTone.quiet,
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final a = _a;
    final bottom = a == null ? null : _bottomAction(a);
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          FlowTopBar(title: tr('Tu cita'), subtitle: a?.businessName, onBack: () => _back(context)),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: Soft.ink))
                : a == null
                    ? Center(child: Text(tr('No encontramos esta cita.'), style: _ink.copyWith(fontSize: 15)))
                    : RefreshIndicator(
                        color: Soft.ink,
                        onRefresh: _load,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                          children: _body(a),
                        ),
                      ),
          ),
          if (bottom != null) bottom,
        ],
      ),
    );
  }

  List<Widget> _body(CustomerAppointment a) {
    final failed = const {'declined', 'cancelled', 'no_show'}.contains(a.status);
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
      'cancelled' => a.statusNote ?? tr('Puedes elegir otro horario cuando quieras.'),
      'no_show' => tr('Puedes agendar otra cuando quieras.'),
      _ => null,
    };
    final current = switch (a.status) { 'requested' => 0, 'confirmed' => 1, 'completed' => 3, _ => 0 };
    final day = _cap(DateFormat(dpat("EEEE d 'de' MMMM"), dateLocale).format(a.startsAt));

    return [
      if (failed)
        _FailedCard(headline: headline, reason: sub ?? '')
      else ...[
        _LiveLabel(live: a.upcoming, text: a.upcoming ? a.statusLabel : tr('Terminada')),
        const SizedBox(height: 8),
        Text(headline, style: _ink.copyWith(fontSize: 26, height: 1.2, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
        if (sub != null) ...[
          const SizedBox(height: 8),
          Text(sub, style: _soft.copyWith(fontSize: 15, height: 1.45)),
        ],
      ],
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        decoration: BoxDecoration(color: failed ? Soft.grey : Soft.blueTile, borderRadius: BorderRadius.circular(24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(day, style: TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600, color: failed ? AppTheme.textSecondary : Soft.accentDeep)),
            Text(
              '${_hm.format(a.startsAt)} – ${_hm.format(a.endsAt)}',
              style: TextStyle(
                fontFamily: 'Jakarta',
                fontSize: 36,
                height: 1.15,
                fontWeight: FontWeight.w800,
                color: failed ? AppTheme.textSecondary : Soft.ink,
                letterSpacing: -1,
                decoration: failed ? TextDecoration.lineThrough : null,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              [a.serviceName, tr('{0} min', [a.durationMinutes]), if (a.staffName != null) tr('con {0}', [a.staffName])].join(', '),
              style: _ink.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
      if (!failed) ...[
        const SizedBox(height: 24),
        _SegmentBar(count: 3, current: current),
        const SizedBox(height: 12),
        _StepLabels(steps: [tr('Solicitada'), tr('Confirmada'), tr('Atendida')], current: current),
      ],
      const SizedBox(height: 24),
      _BusinessCard(
        name: a.businessName ?? tr('Negocio'),
        logo: a.businessLogo,
        phone: a.businessPhone,
        address: a.businessAddress,
        onOpen: () => context.push('/consumer/business/${a.businessId}'),
      ),
      if (a.price != null) ...[
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), border: Border.all(color: Soft.line)),
          child: Column(
            children: [
              MoneyRow(a.serviceName, formatMoney(a.price, a.currency)),
              if (a.discount > 0)
                MoneyRow(a.promotionTitle ?? tr('Promoción'), '−${formatMoney(a.discount, a.currency)}',
                    icon: Icons.local_offer_outlined, color: AppTheme.successColor),
              MoneyRow(tr('Pagas en el negocio'), formatMoney(a.total ?? a.price, a.currency), strong: true),
            ],
          ),
        ),
      ],
      if (a.notes != null) ...[
        const SizedBox(height: 12),
        InfoNote(icon: Icons.sticky_note_2_outlined, text: a.notes!),
      ],
    ];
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
