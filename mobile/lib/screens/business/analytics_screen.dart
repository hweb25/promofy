import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../models/business.dart';
import '../../models/promotion.dart';
import '../../providers/business_provider.dart';
import '../../providers/insights_provider.dart';
import '../../providers/promotion_provider.dart';
import '../../services/insights_service.dart';
import '../../widgets/business_ui.dart';
import '../../widgets/charts.dart';
import '../../widgets/effects.dart';
import 'package:promofy/config/i18n.dart';

final _labels = {
  'notification_sent': tr('Enviadas'),
  'notification_opened': tr('Abiertas'),
  'promotion_viewed': tr('Vistas'),
  'offer_claimed': tr('Canjeadas'),
  'offer_redeemed': tr('Usadas'),
};
const _colors = {
  'notification_sent': Color(0xFFBCD3FF),
  'notification_opened': AppTheme.infoColor,
  'promotion_viewed': AppTheme.accentColor,
  'offer_claimed': AppTheme.primaryColor,
  'offer_redeemed': AppTheme.secondaryColor,
};
const _icons = {
  'notification_sent': Icons.campaign_rounded,
  'notification_opened': Icons.visibility_rounded,
  'promotion_viewed': Icons.touch_app_rounded,
  'offer_claimed': Icons.back_hand_rounded,
  'offer_redeemed': Icons.check_circle_rounded,
};

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final business = ref.watch(myBusinessProvider);
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: business.when(
        data: (biz) => biz == null ? const _NoBusiness() : _body(biz),
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
        error: (_, __) => _ErrorState(onRetry: () => ref.invalidate(myBusinessProvider)),
      ),
    );
  }

  Widget _body(Business biz) {
    final key = (businessId: biz.id, days: _days);
    final events = ref.watch(businessEventsProvider(key));
    final promos = ref.watch(businessPromotionsProvider(biz.id)).valueOrNull ?? const <Promotion>[];

    return RefreshIndicator(
      color: AppTheme.primaryColor,
      onRefresh: () async => ref.invalidate(businessEventsProvider(key)),
      child: CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true,
          backgroundColor: AppTheme.backgroundColor,
          surfaceTintColor: Colors.transparent,
          centerTitle: false,
          title: Text(tr('Estadísticas'), style: TextStyle(fontFamily: 'Jakarta', fontSize: 22, fontWeight: FontWeight.w700)),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(52),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Container(
                height: 42,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: AppTheme.surfaceColor, borderRadius: BorderRadius.circular(14), boxShadow: AppTheme.softShadow),
                child: Row(
                  children: [7, 30, 90].map((d) {
                    final on = _days == d;
                    return Expanded(
                      child: PressableScale(
                        onTap: () => setState(() => _days = d),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: on ? kInk : Colors.transparent, borderRadius: BorderRadius.circular(10)),
                          child: Text(tr('{0} días', [d]),
                              style: TextStyle(
                                fontFamily: 'Jakarta',
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: on ? Colors.white : AppTheme.textSecondary,
                              )),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
        events.when(
          data: (ev) => _Content(events: ev, days: _days, promos: promos),
          loading: () => const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
          ),
          error: (_, __) => SliverFillRemaining(hasScrollBody: false, child: _ErrorState(onRetry: () => ref.invalidate(businessEventsProvider(key)))),
        ),
      ]),
    );
  }
}

class _Content extends StatelessWidget {
  final List<AnalyticsEvent> events;
  final int days;
  final List<Promotion> promos;
  const _Content({required this.events, required this.days, required this.promos});

  @override
  Widget build(BuildContext context) {
    final s = DailySeries.fromEvents(events, days);
    final sent = s.total('notification_sent');
    final opened = s.total('notification_opened');
    final claimed = s.total('offer_claimed');
    final redeemed = s.total('offer_redeemed');

    // Busiest hours (claims + redemptions)
    final hours = List<int>.filled(24, 0);
    for (final e in events) {
      if (e.type == 'offer_claimed' || e.type == 'offer_redeemed') hours[e.createdAt.toLocal().hour]++;
    }
    final peakVal = hours.fold<int>(0, (a, b) => a > b ? a : b);
    final peak = hours.indexOf(peakVal);

    // Per promotion
    final per = <String, Map<String, int>>{};
    for (final e in events) {
      if (e.promotionId == null) continue;
      final m = per.putIfAbsent(e.promotionId!, () => {});
      m[e.type] = (m[e.type] ?? 0) + 1;
    }
    final ranking = promos
        .map((p) => (p: p, c: per[p.id] ?? const <String, int>{}))
        .toList()
      ..sort((a, b) => (b.c['offer_redeemed'] ?? 0).compareTo(a.c['offer_redeemed'] ?? 0) != 0
          ? (b.c['offer_redeemed'] ?? 0).compareTo(a.c['offer_redeemed'] ?? 0)
          : (b.c['offer_claimed'] ?? 0).compareTo(a.c['offer_claimed'] ?? 0));

    final funnelMax = kFunnelEvents.map(s.total).fold<int>(1, (a, b) => a > b ? a : b);

    Widget card(Widget child, {EdgeInsets padding = const EdgeInsets.all(18)}) => Container(
          padding: padding,
          decoration: BoxDecoration(color: AppTheme.surfaceColor, borderRadius: BorderRadius.circular(22), boxShadow: AppTheme.softShadow),
          child: child,
        );

    final children = <Widget>[
      // KPIs
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.15,
        padding: EdgeInsets.zero,
        children: [
          TrendStatCard(label: tr('Alcance'), value: NumberFormat.compact().format(sent), icon: Icons.campaign_rounded, color: _colors['notification_sent']!,
              series: s.series['notification_sent'], trend: s.trend('notification_sent')),
          TrendStatCard(label: tr('Tasa de apertura'), value: pctLabel(opened, sent), icon: Icons.visibility_rounded, color: AppTheme.infoColor,
              series: s.series['notification_opened'], hint: tr('{0} abiertas', [opened])),
          TrendStatCard(label: tr('Canjeadas'), value: NumberFormat.compact().format(claimed), icon: Icons.back_hand_rounded, color: AppTheme.primaryColor,
              series: s.series['offer_claimed'], trend: s.trend('offer_claimed')),
          TrendStatCard(label: tr('Usadas'), value: NumberFormat.compact().format(redeemed), icon: Icons.check_circle_rounded, color: AppTheme.secondaryColor,
              series: s.series['offer_redeemed'], trend: s.trend('offer_redeemed'), hint: tr('{0} de los canjes', [pctLabel(redeemed, claimed)])),
        ],
      ),
      const SizedBox(height: 16),

      // Chart
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Rendimiento en el tiempo'), style: TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        Text(tr('Toca o desliza en la gráfica para ver cada día'), style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textLight)),
        const SizedBox(height: 14),
        if (events.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Text(tr('Todavía no hay actividad en este periodo'), style: TextStyle(fontFamily: 'Jakarta', color: AppTheme.textLight)),
            ),
          )
        else
          LineChart(
            days: s.days,
            series: ['notification_opened', 'offer_claimed', 'offer_redeemed']
                .map((k) => ChartSeries(_labels[k]!, _colors[k]!, s.series[k]!))
                .toList(),
          ),
      ])),
      const SizedBox(height: 16),

      // Funnel
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Embudo de conversión'), style: TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        const SizedBox(height: 14),
        for (var i = 0; i < kFunnelEvents.length; i++)
          Builder(builder: (_) {
            final k = kFunnelEvents[i];
            final v = s.total(k);
            final prev = i == 0 ? null : s.total(kFunnelEvents[i - 1]);
            final c = _colors[k]!;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: c.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                  child: Icon(_icons[k], color: c, size: 17),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text(_labels[k]!, style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary)),
                      const Spacer(),
                      Text('$v', style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                      if (prev != null) ...[
                        const SizedBox(width: 6),
                        Text(pctLabel(v, prev), style: const TextStyle(fontFamily: 'Jakarta', fontSize: 11, color: AppTheme.textLight)),
                      ],
                    ]),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: v / funnelMax),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (_, f, __) => LinearProgressIndicator(value: f, minHeight: 8, color: c, backgroundColor: c.withOpacity(0.1)),
                      ),
                    ),
                  ]),
                ),
              ]),
            );
          }),
      ])),
      const SizedBox(height: 16),

      // Busiest hours
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(tr('Horas con más movimiento'), style: TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          ),
          if (peakVal > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
              child: Text(tr('Pico {0}:00', [peak.toString().padLeft(2, '0')]),
                  style: const TextStyle(fontFamily: 'Jakarta', fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primaryColor)),
            ),
        ]),
        Text(tr('Cuándo canjean y usan tus clientes'), style: TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textLight)),
        const SizedBox(height: 14),
        HourBars(hours: hours),
      ])),
      const SizedBox(height: 16),

      // Ranking
      card(
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 18, 18, 6),
            child: Text('Mejores promociones', style: TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          ),
          if (ranking.isEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(18, 6, 18, 18),
              child: Text(tr('Crea una promoción para ver cómo funciona.'), style: TextStyle(fontFamily: 'Jakarta', color: AppTheme.textLight)),
            )
          else
            ...ranking.take(8).toList().asMap().entries.map((e) {
              final i = e.key;
              final p = e.value.p;
              final c = e.value.c;
              final red = c['offer_redeemed'] ?? 0;
              final cl = c['offer_claimed'] ?? 0;
              return ListTile(
                leading: SizedBox(
                  width: 52,
                  height: 44,
                  child: Stack(children: [
                    PromoBanner(imageUrl: p.imageUrl, offer: '', height: 44, radius: BorderRadius.circular(12)),
                    Positioned(
                      left: 4,
                      top: 4,
                      child: Container(
                        width: 18,
                        height: 18,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: i == 0 ? AppTheme.accentColor : kInk, shape: BoxShape.circle),
                        child: Text('${i + 1}', style: const TextStyle(fontFamily: 'Jakarta', fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
                      ),
                    ),
                  ]),
                ),
                title: Text(p.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                subtitle: Text(tr('{0} · {1} canjeadas', [p.discountLabel, cl]),
                    style: const TextStyle(fontFamily: 'Jakarta', fontSize: 12, color: AppTheme.textLight)),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('$red', style: const TextStyle(fontFamily: 'Jakarta', fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.secondaryColor)),
                  const Text('redeemed', style: TextStyle(fontFamily: 'Jakarta', fontSize: 10, color: AppTheme.textLight)),
                ]),
              );
            }),
          const SizedBox(height: 8),
        ]),
        padding: EdgeInsets.zero,
      ),
      const SizedBox(height: 16),

      if (redeemed > 0)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.secondaryColor.withOpacity(0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.secondaryColor.withOpacity(0.2)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.emoji_events_rounded, color: AppTheme.secondaryColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                tr('{0} cliente{1} llegaron por Promofy en los últimos {2} días. {3}', [redeemed, redeemed == 1 ? '' : 's', days, ranking.isNotEmpty && (ranking.first.c['offer_redeemed'] ?? 0) > 0 ? tr('"{0}" es tu mejor promoción.', [ranking.first.p.title]) : '']),
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary, height: 1.5),
              ),
            ),
          ]),
        ),
      const SizedBox(height: 28),
    ];

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      sliver: SliverList(
        delegate: SliverChildListDelegate(
          children
              .asMap()
              .entries
              .map((e) => e.value.animate().fadeIn(delay: Duration(milliseconds: 40 * e.key), duration: 300.ms))
              .toList(),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.cloud_off_rounded, size: 52, color: AppTheme.textLight),
          const SizedBox(height: 12),
          Text(tr('No se pudieron cargar las estadísticas'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          ElevatedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded, size: 18), label: Text(tr('Reintentar'))),
        ]),
      ),
    );
  }
}

class _NoBusiness extends StatelessWidget {
  const _NoBusiness();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.insights_rounded, size: 52, color: AppTheme.textLight),
          const SizedBox(height: 12),
          Text(tr('Todavía no hay estadísticas'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            tr('Configura tu negocio y publica una promoción para empezar a ver resultados.'),
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: AppTheme.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: () => context.go('/business/profile'), child: Text(tr('Configurar negocio'))),
        ]),
      ),
    );
  }
}
