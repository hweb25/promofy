import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_config.dart';
import '../../config/theme.dart';
import '../../models/business.dart';
import '../../models/promotion.dart';
import '../../providers/business_provider.dart';
import '../../providers/insights_provider.dart';
import '../../providers/promotion_provider.dart';
import '../../services/inbox_service.dart';
import '../../services/insights_service.dart';
import '../../widgets/business_ui.dart';
import '../../widgets/effects.dart';
import '../../widgets/soft_ui.dart';
import 'package:promofy/config/i18n.dart';

const _kDays = 14;

class BusinessHomeScreen extends ConsumerWidget {
  const BusinessHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final business = ref.watch(myBusinessProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      body: business.when(
        data: (biz) => biz == null ? const _BusinessSetupPrompt() : _Dashboard(biz: biz),
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
        error: (e, _) => _ErrorState(
          message: tr('No se pudo cargar tu negocio'),
          onRetry: () => ref.invalidate(myBusinessProvider),
        ),
      ),
    );
  }
}

// ── Dashboard ─────────────────────────────────────────────────────────────────
class _Dashboard extends ConsumerStatefulWidget {
  final Business biz;
  const _Dashboard({required this.biz});

  @override
  ConsumerState<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<_Dashboard> {
  String _filter = 'all';

  Business get biz => widget.biz;

  Future<void> _refresh() async {
    ref.invalidate(businessEventsProvider((businessId: biz.id, days: _kDays)));
    ref.invalidate(businessPromotionsProvider(biz.id));
    ref.invalidate(businessRedemptionsProvider(biz.id));
    ref.invalidate(myBusinessProvider);
  }

  @override
  Widget build(BuildContext context) {
    final events = ref.watch(businessEventsProvider((businessId: biz.id, days: _kDays)));
    final promotions = ref.watch(businessPromotionsProvider(biz.id));
    final redemptions = ref.watch(businessRedemptionsProvider(biz.id));
    final promos = promotions.valueOrNull ?? const <Promotion>[];
    final liveCount = promos.where((p) => effectivePromoStatus(p) == 'active').length;

    return RefreshIndicator(
      color: AppTheme.primaryColor,
      onRefresh: _refresh,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _Hero(biz: biz, liveCount: liveCount)),
          if (!biz.isLive) SliverToBoxAdapter(child: _OnboardingBanner(status: biz.onboardingStatus)),
          if (biz.isLive) SliverToBoxAdapter(child: _OrdersCard(businessId: biz.id)),

          // ── Stats ─────────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('ÚLTIMOS 14 DÍAS'),
                    style: TextStyle(
                        fontFamily: 'Jakarta',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: AppTheme.textLight)),
                const SizedBox(height: 10),
                events.when(
                  data: (ev) => _StatsGrid(series: DailySeries.fromEvents(ev, _kDays)),
                  loading: () => const _GridSkeleton(),
                  error: (_, __) => _InlineError(
                    onRetry: () => ref.invalidate(businessEventsProvider((businessId: biz.id, days: _kDays))),
                  ),
                ),
              ]),
            ),
          ),

          // ── Latest redemptions ───────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 8, 4),
              child:
                  SectionTitle(tr('Últimos códigos'), action: tr('Validar'), onAction: () => context.go('/business/scanner')),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: redemptions.when(
                data: (list) => _RedemptionsCard(list: list.take(4).toList()),
                loading: () => const _BoxSkeleton(height: 120),
                error: (_, __) => _InlineError(onRetry: () => ref.invalidate(businessRedemptionsProvider(biz.id))),
              ),
            ),
          ),

          // ── Promotions ───────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 8, 8),
              child: SectionTitle(tr('Tus promociones'),
                  action: '+ Nueva', onAction: () => context.push('/business/promotions/create')),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: ['all', 'active', 'scheduled', 'paused', 'draft', 'expired'].map((f) {
                  final count = f == 'all' ? promos.length : promos.where((p) => effectivePromoStatus(p) == f).length;
                  final on = _filter == f;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: PressableScale(
                      onTap: () => setState(() => _filter = f),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: on ? kInk : AppTheme.surfaceColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${f == 'active' ? 'Activa' : f[0].toUpperCase() + f.substring(1)}  $count',
                          style: TextStyle(
                            fontFamily: 'Jakarta',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: on ? Colors.white : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 14)),

          promotions.when(
            data: (all) {
              final list = _filter == 'all' ? all : all.where((p) => effectivePromoStatus(p) == _filter).toList();
              if (all.isEmpty) {
                return SliverToBoxAdapter(
                    child: _EmptyPromotions(onCreate: () => context.push('/business/promotions/create')));
              }
              if (list.isEmpty) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: Text(tr('Todavía no hay nada aquí'),
                          style: TextStyle(fontFamily: 'Jakarta', color: AppTheme.textLight)),
                    ),
                  ),
                );
              }
              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _PromoCard(
                        promo: list[index],
                        onTap: () => _showActions(list[index], liveCount),
                      ),
                    ).animate().fadeIn(delay: Duration(milliseconds: 40 * index), duration: 300.ms).slideY(
                        begin: 0.08,
                        end: 0,
                        delay: Duration(milliseconds: 40 * index),
                        duration: 300.ms,
                        curve: Curves.easeOut),
                    childCount: list.length,
                  ),
                ),
              );
            },
            loading: () => const SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(child: _BoxSkeleton(height: 200)),
            ),
            error: (_, __) => SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: _InlineError(onRetry: () => ref.invalidate(businessPromotionsProvider(biz.id))),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 28)),
        ],
      ),
    );
  }

  // ── Promotion actions ──────────────────────────────────────────────────────
  void _showActions(Promotion p, int liveCount) {
    HapticFeedback.selectionClick();
    final status = effectivePromoStatus(p);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(
              child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppTheme.dividerColor, borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: Text(p.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontFamily: 'Jakarta', fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
              ),
              StatusPill(status: status),
            ]),
            const SizedBox(height: 4),
            Text(
                '${p.currentRedemptions}${p.maxTotalRedemptions != null ? ' / ${p.maxTotalRedemptions}' : ''} usadas · termina ${DateFormat('d MMM').format(p.endsAt)}',
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textSecondary)),
            const SizedBox(height: 12),
            _ActionTile(
              icon: Icons.edit_rounded,
              label: tr('Editar promoción'),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/business/promotions/create', extra: p);
              },
            ),
            if (status != 'expired')
              _ActionTile(
                icon: p.status == 'active' ? Icons.pause_circle_rounded : Icons.play_circle_rounded,
                label: p.status == 'active' ? tr('Pausar') : tr('Activar'),
                color: p.status == 'active' ? AppTheme.warningColor : AppTheme.secondaryColor,
                onTap: () {
                  Navigator.pop(ctx);
                  _toggle(p, liveCount);
                },
              ),
            _ActionTile(
              icon: Icons.copy_rounded,
              label: tr('Duplicar como borrador'),
              onTap: () {
                Navigator.pop(ctx);
                _duplicate(p);
              },
            ),
            _ActionTile(
              icon: Icons.delete_rounded,
              label: tr('Eliminar'),
              color: AppTheme.errorColor,
              onTap: () {
                Navigator.pop(ctx);
                _delete(p);
              },
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _toggle(Promotion p, int liveCount) async {
    final goingLive = p.status != 'active';
    if (goingLive && !biz.isLive) {
      showPromofySnack(context, tr('Tu negocio aún no está aprobado: podrás activar promociones cuando aprobemos tu solicitud.'),
          error: true);
      return;
    }
    final limit = AppConfig.tierPromotionLimits[biz.subscriptionTier] ?? 1;
    if (goingLive && liveCount >= limit) {
      showPromofySnack(context,
          tr('Tu plan {0} permite {1} promocion{2} activa{3}. Pausa una o mejora tu plan.', [AppConfig.tierName(biz.subscriptionTier), limit, limit == 1 ? '' : 'es', limit == 1 ? '' : 's']),
          error: true);
      return;
    }
    try {
      await ref.read(promotionServiceProvider).updatePromotion(p.id, {'status': goingLive ? 'active' : 'paused'});
      HapticFeedback.mediumImpact();
      if (mounted) showPromofySnack(context, goingLive ? tr('La promoción está activa') : tr('Promoción pausada'));
      ref.invalidate(businessPromotionsProvider(biz.id));
    } catch (_) {
      if (mounted) showPromofySnack(context, tr('No se pudo actualizar la promoción'), error: true);
    }
  }

  Future<void> _duplicate(Promotion p) async {
    final length = p.endsAt.difference(p.startsAt);
    final data = p.toJson()
      ..['title'] = '${p.title} (copia)'
      ..['status'] = 'draft'
      ..['starts_at'] = DateTime.now().toUtc().toIso8601String()
      ..['ends_at'] =
          DateTime.now().add(length.inHours < 24 ? const Duration(days: 1) : length).toUtc().toIso8601String();
    try {
      await ref.read(promotionServiceProvider).createPromotion(data);
      if (mounted) showPromofySnack(context, tr('Duplicada como borrador'));
      ref.invalidate(businessPromotionsProvider(biz.id));
    } catch (_) {
      if (mounted) showPromofySnack(context, tr('No se pudo duplicar'), error: true);
    }
  }

  Future<void> _delete(Promotion p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('¿Eliminar promoción?')),
        content: Text(tr('"{0}" se eliminará para siempre.', [p.title]), style: const TextStyle(fontFamily: 'Jakarta')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancelar'))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: Text(tr('Eliminar')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(promotionServiceProvider).deletePromotion(p.id);
      if (mounted) showPromofySnack(context, tr('Promoción eliminada'));
      ref.invalidate(businessPromotionsProvider(biz.id));
    } catch (_) {
      if (mounted) showPromofySnack(context, tr('No se pudo eliminar'), error: true);
    }
  }
}

// ── Hero ──────────────────────────────────────────────────────────────────────
class _Hero extends StatelessWidget {
  final Business biz;
  final int liveCount;
  const _Hero({required this.biz, required this.liveCount});

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return tr('Buenos días,');
    if (h < 18) return tr('Buenas tardes,');
    return tr('Buenas noches,');
  }

  @override
  Widget build(BuildContext context) {
    final radius = biz.geofenceRadiusMeters < 1000
        ? '${biz.geofenceRadiusMeters} m'
        : '${(biz.geofenceRadiusMeters / 1000).toStringAsFixed(1)} km';
    return ColoredBox(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              SoftIconButton(
                icon: Icons.qr_code_scanner_rounded,
                onTap: () => context.go('/business/scanner'),
              ),
              const Spacer(),
              PressableScale(
                onTap: () => context.go('/business/profile'),
                child: biz.logoUrl != null && biz.logoUrl!.isNotEmpty
                    ? LogoAvatar(biz.logoUrl, size: 50, radius: 17)
                    : Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(17)),
                        child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 22),
                      ),
              ),
            ]),
            const SizedBox(height: 28),
            Text(_greeting, style: Soft.hello),
            Row(children: [
              Flexible(
                child: Text(biz.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: Soft.display),
              ),
              if (biz.isVerified) ...[
                const SizedBox(width: 8),
                const Icon(Icons.verified_rounded, color: AppTheme.primaryColor, size: 24),
              ],
            ]),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _HeroChip(
                icon: Icons.workspace_premium_outlined,
                label: tr('Plan {0}', [AppConfig.tierName(biz.subscriptionTier)]),
              ),
              _HeroChip(icon: Icons.radar_rounded, label: tr('Radio {0}', [radius])),
              _HeroChip(icon: Icons.circle, label: '$liveCount activas', dot: liveCount > 0),
            ]),
            const SizedBox(height: 22),
            DarkCta(
              title: liveCount == 0
                  ? tr('Publica una oferta y llega a quien pasa frente a tu puerta')
                  : tr('Sigue así: lanza otra oferta hoy'),
              secondary: tr('Validar'),
              primary: tr('Nueva promo'),
              onSecondary: () => context.go('/business/scanner'),
              onPrimary: () => context.push('/business/promotions/create'),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Shown until the business is approved and has accepted the contract.
/// The form (fiscal data and documents) lives on the web dashboard.
class _OnboardingBanner extends StatelessWidget {
  final String status;
  const _OnboardingBanner({required this.status});

  @override
  Widget build(BuildContext context) {
    final (IconData icon, String title, String text, String cta) = switch (status) {
      'pending' => (
          Icons.hourglass_top_rounded,
          tr('Estamos revisando tu solicitud'),
          tr('Te escribimos por correo en 1 a 2 días hábiles. Mientras, puedes preparar promociones como borrador.'),
          tr('Ver solicitud'),
        ),
      'changes' => (
          Icons.edit_note_rounded,
          tr('Necesitamos un cambio'),
          tr('Revisa lo que falta en tu solicitud y envíala de nuevo.'),
          tr('Ver qué falta'),
        ),
      'approved' => (
          Icons.verified_rounded,
          tr('¡Aprobado! Falta el contrato'),
          tr('Descarga la guía, acepta el contrato y tu negocio aparece en la app.'),
          tr('Aceptar contrato'),
        ),
      'rejected' => (
          Icons.info_outline_rounded,
          tr('Tu solicitud no fue aprobada'),
          tr('Mira el motivo en tu panel web o escríbenos a soporte.'),
          tr('Ver detalles'),
        ),
      _ => (
          Icons.assignment_outlined,
          tr('Tu negocio aún no aparece en la app'),
          tr('Completa tu solicitud con tus datos fiscales y documentos para activarlo.'),
          tr('Completar solicitud'),
        ),
    };
    final strong = status == 'approved' || status == 'draft';
    final fg = strong ? Colors.white : kInk;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(
          color: strong ? AppTheme.primaryColor : const Color(0xFFEEF4FF),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: fg, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title,
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: fg)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(text, style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, height: 1.35, color: fg.withValues(alpha: 0.85))),
          const SizedBox(height: 12),
          PressableScale(
            onTap: () async {
              final ok = await launchUrl(Uri.parse(AppConfig.businessApplicationUrl), mode: LaunchMode.externalApplication);
              if (!ok && context.mounted) {
                showPromofySnack(context, tr('Abre {0} en tu navegador', [AppConfig.businessApplicationUrl]), error: true);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(color: strong ? Colors.white : kInk, borderRadius: BorderRadius.circular(999)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(cta,
                    style: TextStyle(
                        fontFamily: 'Jakarta',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: strong ? kInk : Colors.white)),
                const SizedBox(width: 6),
                Icon(Icons.open_in_new_rounded, size: 15, color: strong ? kInk : Colors.white),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Pickup / delivery orders and appointments: opens the inbox, with what waits for an answer.
class _OrdersCard extends StatelessWidget {
  final String businessId;
  const _OrdersCard({required this.businessId});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: PressableScale(
        onTap: () => context.go('/business/inbox'),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          decoration: BoxDecoration(color: const Color(0xFFEEF4FF), borderRadius: BorderRadius.circular(20)),
          child: FutureBuilder<int>(
            future: InboxService.waiting(businessId),
            builder: (context, snap) {
              final n = snap.data ?? 0;
              return Row(children: [
                const Icon(Icons.receipt_long_rounded, color: AppTheme.primaryColor, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('Pedidos y citas'),
                        style: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
                    const SizedBox(height: 2),
                    Text(
                      n > 0
                          ? (n == 1 ? tr('1 espera tu respuesta') : tr('{0} esperan tu respuesta', [n]))
                          : tr('Para recoger, a domicilio y citas, sin comisión. Atiéndelos desde aquí.'),
                      style: TextStyle(
                        fontFamily: 'Jakarta',
                        fontSize: 12.5,
                        height: 1.35,
                        color: n > 0 ? Soft.accentDeep : AppTheme.textSecondary,
                        fontWeight: n > 0 ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ]),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded, size: 22, color: kInk),
              ]);
            },
          ),
        ),
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool dot;
  const _HeroChip({required this.icon, required this.label, this.dot = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: Soft.grey, borderRadius: BorderRadius.circular(14)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: icon == Icons.circle ? 8 : 15, color: dot ? const Color(0xFF22B573) : kInk),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w600, color: kInk)),
      ]),
    );
  }
}

// ── Stats ─────────────────────────────────────────────────────────────────────
class _StatsGrid extends StatelessWidget {
  final DailySeries series;
  const _StatsGrid({required this.series});

  @override
  Widget build(BuildContext context) {
    final sent = series.total('notification_sent');
    final opened = series.total('notification_opened');
    final claimed = series.total('offer_claimed');
    final redeemed = series.total('offer_redeemed');
    final cards = [
      TrendStatCard(
        label: tr('Alcanzados'),
        value: NumberFormat.compact().format(sent),
        icon: Icons.campaign_rounded,
        color: const Color(0xFF8FB5FF),
        series: series.series['notification_sent'],
        trend: series.trend('notification_sent'),
      ),
      TrendStatCard(
        label: tr('Abiertas'),
        value: NumberFormat.compact().format(opened),
        icon: Icons.visibility_rounded,
        color: const Color(0xFF5C8FFF),
        series: series.series['notification_opened'],
        hint: tr('{0} de apertura', [pctLabel(opened, sent)]),
      ),
      TrendStatCard(
        label: tr('Usadas'),
        value: NumberFormat.compact().format(redeemed),
        icon: Icons.check_circle_rounded,
        color: AppTheme.secondaryColor,
        series: series.series['offer_redeemed'],
        trend: series.trend('offer_redeemed'),
      ),
      TrendStatCard(
        label: tr('Conversión'),
        value: pctLabel(redeemed, sent),
        icon: Icons.trending_up_rounded,
        color: AppTheme.primaryColor,
        hint: tr('{0} canjeadas', [claimed]),
      ),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.15,
      padding: EdgeInsets.zero,
      children: cards,
    );
  }
}

// ── Redemptions ───────────────────────────────────────────────────────────────
class _RedemptionsCard extends StatelessWidget {
  final List<BusinessRedemption> list;
  const _RedemptionsCard({required this.list});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          color: AppTheme.surfaceColor, borderRadius: BorderRadius.circular(20), boxShadow: AppTheme.softShadow),
      child: list.isEmpty
          ? Padding(
              padding: EdgeInsets.all(22),
              child: Row(children: [
                Icon(Icons.confirmation_number_outlined, color: AppTheme.textLight),
                SizedBox(width: 12),
                Expanded(
                  child: Text(tr('Aquí aparecerán los códigos que canjeen tus clientes.'),
                      style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary)),
                ),
              ]),
            )
          : Column(
              children: list.map((r) {
                final s = r.effectiveStatus;
                final c = s == 'redeemed'
                    ? AppTheme.secondaryColor
                    : s == 'claimed'
                        ? AppTheme.primaryColor
                        : AppTheme.textLight;
                return ListTile(
                  onTap: s == 'claimed' ? () => context.go('/business/scanner', extra: r.code) : null,
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: c.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                    child: Icon(Icons.confirmation_number_rounded, color: c, size: 20),
                  ),
                  title: Text(r.promotionTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontFamily: 'Jakarta',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary)),
                  subtitle: Text(
                      '${r.customerName} · ${DateFormat('d MMM, HH:mm').format(r.redeemedAt ?? r.claimedAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textLight)),
                  trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(r.code,
                            style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textSecondary)),
                        Text(s == 'claimed' ? tr('Toca para validar') : s,
                            style:
                                TextStyle(fontFamily: 'Jakarta', fontSize: 10, fontWeight: FontWeight.w700, color: c)),
                      ]),
                );
              }).toList(),
            ),
    );
  }
}

// ── Promotion card ────────────────────────────────────────────────────────────
class _PromoCard extends StatelessWidget {
  final Promotion promo;
  final VoidCallback onTap;
  const _PromoCard({required this.promo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final status = effectivePromoStatus(promo);
    final cap = promo.maxTotalRedemptions;
    final fill = cap != null && cap > 0 ? (promo.currentRedemptions / cap).clamp(0.0, 1.0) : null;
    return PressableScale(
      onTap: onTap,
      pressedScale: 0.98,
      child: Container(
        decoration: BoxDecoration(
            color: AppTheme.surfaceColor, borderRadius: BorderRadius.circular(20), boxShadow: AppTheme.softShadow),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PromoBanner(
            imageUrl: promo.imageUrl,
            offer: promo.discountLabel,
            title: promo.title,
            height: 118,
            topRight: StatusPill(status: status, onDark: true),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.calendar_today_rounded, size: 12, color: AppTheme.textLight),
                    const SizedBox(width: 4),
                    Text('${DateFormat('d MMM').format(promo.startsAt)} – ${DateFormat('d MMM').format(promo.endsAt)}',
                        style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textSecondary)),
                    if (promo.activeTimeStart != null) ...[
                      const SizedBox(width: 10),
                      const Icon(Icons.access_time_rounded, size: 12, color: AppTheme.textLight),
                      const SizedBox(width: 4),
                      Text(
                          '${promo.activeTimeStart!.substring(0, 5)}–${(promo.activeTimeEnd ?? '').padRight(5).substring(0, 5)}',
                          style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textSecondary)),
                    ],
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Text(tr('{0}{1} usadas', [promo.currentRedemptions, cap != null ? ' / $cap' : '']),
                        style: const TextStyle(
                            fontFamily: 'Jakarta',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary)),
                    if (fill != null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: fill,
                            minHeight: 6,
                            backgroundColor: AppTheme.dividerColor,
                            color: AppTheme.secondaryColor,
                          ),
                        ),
                      ),
                    ],
                  ]),
                ]),
              ),
              const Icon(Icons.more_vert_rounded, color: AppTheme.textLight),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;
  const _ActionTile({required this.icon, required this.label, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.textPrimary;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
            color: (color ?? AppTheme.textSecondary).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: c, size: 20),
      ),
      title: Text(label, style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600, color: c)),
      onTap: onTap,
    );
  }
}

// ── Skeletons / empty / error ─────────────────────────────────────────────────
class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget card() => Expanded(
          child: Container(
              height: 112, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20))),
        );
    return Shimmer.fromColors(
      baseColor: const Color(0xFFECEEF2),
      highlightColor: Colors.white,
      child: Column(children: [
        Row(children: [card(), const SizedBox(width: 12), card()]),
        const SizedBox(height: 12),
        Row(children: [card(), const SizedBox(width: 12), card()]),
      ]),
    );
  }
}

class _BoxSkeleton extends StatelessWidget {
  final double height;
  const _BoxSkeleton({required this.height});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFECEEF2),
      highlightColor: Colors.white,
      child: Container(
          height: height, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20))),
    );
  }
}

class _EmptyPromotions extends StatelessWidget {
  final VoidCallback onCreate;
  const _EmptyPromotions({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 12, 40, 24),
      child: Column(children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.08), shape: BoxShape.circle),
          child: const Icon(Icons.campaign_rounded, size: 38, color: AppTheme.primaryColor),
        ),
        const SizedBox(height: 16),
        Text(tr('Todavía no tienes promociones'), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(
          tr('Crea tu primera promoción para atraer clientes cercanos.'),
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(tr('Crear una promoción'))),
        ),
      ]),
    );
  }
}

class _BusinessSetupPrompt extends StatelessWidget {
  const _BusinessSetupPrompt();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [kInk, kInk2]),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Spacer(),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: AppTheme.floatingShadow),
              child: const Icon(Icons.storefront_rounded, size: 36, color: Colors.white),
            ).animate().scale(begin: const Offset(0.6, 0.6), duration: 500.ms, curve: Curves.easeOutBack),
            const SizedBox(height: 28),
            Text(tr('Configura tu negocio'),
                style: TextStyle(
                    fontFamily: 'Jakarta',
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.15)),
            const SizedBox(height: 10),
            Text(tr('Agrega nombre, categoría y dirección, y empieza a enviar ofertas a quien pase cerca.'),
                style:
                    TextStyle(fontFamily: 'Jakarta', fontSize: 15, color: Colors.white.withOpacity(0.65), height: 1.5)),
            const SizedBox(height: 28),
            for (final s in [
              (Icons.storefront_rounded, tr('Agrega tu negocio')),
              (Icons.campaign_rounded, tr('Crear una promoción')),
              (Icons.qr_code_scanner_rounded, tr('Valida códigos de clientes')),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration:
                        BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
                    child: Icon(s.$1, color: AppTheme.accentLight, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Text(s.$2,
                      style: const TextStyle(
                          fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
                ]),
              ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 56,
              child:
                  ElevatedButton(onPressed: () => context.push('/business/profile/new'), child: const Text('Empezar')),
            ),
          ]),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.cloud_off_rounded, size: 52, color: AppTheme.textLight),
          const SizedBox(height: 12),
          Text(message, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          ElevatedButton.icon(
              onPressed: onRetry, icon: const Icon(Icons.refresh_rounded, size: 18), label: Text(tr('Reintentar'))),
        ]),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  final VoidCallback onRetry;
  const _InlineError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppTheme.errorColor.withOpacity(0.06), borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        const Icon(Icons.error_outline_rounded, color: AppTheme.errorColor, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(tr('No se pudo cargar. Toca para reintentar.'),
              style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary)),
        ),
        TextButton(onPressed: onRetry, child: Text(tr('Reintentar'))),
      ]),
    );
  }
}
