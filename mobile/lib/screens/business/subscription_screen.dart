import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../providers/business_provider.dart';
import '../../services/supabase_service.dart';
import 'package:promofy/config/i18n.dart';

/// Launch offer (supabase/migrations/016_free_plans.sql): while it is on,
/// every plan is free to choose. Falls back to false if the database
/// doesn't have it yet.
final plansFreeProvider = FutureProvider.autoDispose<bool>((ref) async {
  try {
    final res = await SupabaseService.client.rpc('plans_are_free').timeout(const Duration(seconds: 10));
    return res == true;
  } catch (_) {
    return false;
  }
});

/// "Tu plan": what the store's package includes. Plans aren't sold inside
/// the app (Google Play / App Store payment rules): no prices or payment
/// links here. During the launch offer every plan is free, so the owner
/// can switch between them right here.
class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  // Same packages and reach as web-dashboard/src/lib/plans.ts.
  static const _order = ['free', 'premium', 'gold', 'state'];
  static Map<String, (String, String, List<String>)> get _plans => {
    'free': (
      tr('Local'),
      tr('2 km a la redonda'),
      [tr('Avisos a 2 km de tu negocio'), tr('1 promoción activa'), tr('Estadísticas básicas'), tr('Validación con código QR')],
    ),
    'premium': (
      tr('Zona'),
      tr('5 km a la redonda'),
      [
        tr('Avisos a 5 km de tu negocio'),
        tr('Hasta 3 promociones activas'),
        tr('Estadísticas avanzadas'),
        tr('Validación con código QR'),
        tr('Soporte prioritario'),
      ],
    ),
    'gold': (
      tr('Ciudad'),
      tr('Toda tu ciudad'),
      [
        tr('Avisos en toda tu ciudad'),
        tr('Promociones ilimitadas'),
        tr('Estadísticas completas'),
        tr('Mejor posición en el listado'),
        tr('Validación con código QR'),
      ],
    ),
    'state': (
      tr('Estado'),
      tr('Todo tu estado'),
      [
        tr('Avisos en todo tu estado'),
        tr('Promociones ilimitadas'),
        tr('Estadísticas completas'),
        tr('Primer lugar en el listado'),
        tr('Asesor dedicado'),
      ],
    ),
  };

  String? _saving;

  Future<void> _choose(String businessId, String tier) async {
    setState(() => _saving = tier);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final res = await SupabaseService.client
          .rpc('choose_plan', params: {'p_business_id': businessId, 'p_tier': tier})
          .timeout(const Duration(seconds: 15));
      final ok = res is Map && res['success'] == true;
      if (!ok) {
        final msg = res is Map ? res['error']?.toString() : null;
        throw Exception(msg ?? tr('No se pudo cambiar el plan'));
      }
      ref.invalidate(myBusinessProvider);
      ref.invalidate(myBusinessesProvider);
      messenger.showSnackBar(SnackBar(content: Text(tr('¡Listo! Ya tienes el plan {0}.', [_plans[tier]!.$1]))));
    } catch (e) {
      final text = e.toString().replaceFirst('Exception: ', '');
      messenger.showSnackBar(SnackBar(
        content: Text(text.contains('TimeoutException') ? tr('Checa tu conexión y vuelve a intentar') : text),
      ));
    } finally {
      if (mounted) setState(() => _saving = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final business = ref.watch(myBusinessProvider).valueOrNull;
    final free = ref.watch(plansFreeProvider).valueOrNull ?? false;
    final tier = business?.subscriptionTier ?? 'free';
    final (name, reach, features) = _plans[tier] ?? _plans['free']!;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Tu plan'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF3B78FF), AppTheme.accentColor, Color(0xFF1A45B5)],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('PLAN ACTUAL'),
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1)),
                const SizedBox(height: 10),
                Text(name,
                    style: const TextStyle(
                        fontFamily: 'Jakarta', color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(tr('Alcance: {0}', [reach]),
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          if (free && business != null) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppTheme.accentSoft, borderRadius: BorderRadius.circular(16)),
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: tr('Oferta de lanzamiento: todos los planes son gratis. '),
                      style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                  TextSpan(text: tr('Elige hasta dónde llegan tus avisos. Lo cambias cuando quieras.')),
                ]),
                style: TextStyle(fontSize: 14, height: 1.45, color: AppTheme.textSecondary),
              ),
            ),
            const SizedBox(height: 24),
            Text(tr('Elige tu plan'), style: TextStyle(fontFamily: 'Jakarta', fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            for (final t in _order)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _PlanOption(
                  name: _plans[t]!.$1,
                  reach: _plans[t]!.$2,
                  features: _plans[t]!.$3,
                  current: t == tier,
                  saving: _saving == t,
                  onChoose: _saving == null ? () => _choose(business.id, t) : null,
                ),
              ),
          ] else ...[
            const SizedBox(height: 24),
            const Text('Incluye', style: TextStyle(fontFamily: 'Jakarta', fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            _FeatureList(features: features),
          ],
          const SizedBox(height: 20),
          Text(
            tr('El alcance es la distancia desde tu negocio a la que las personas reciben el aviso de tus ofertas. Se aplica a todas tus promociones activas.'),
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _FeatureList extends StatelessWidget {
  const _FeatureList({required this.features});

  final List<String> features;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final f in features)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFE8EAF0)))),
            child: Text(f, style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary)),
          ),
      ],
    );
  }
}

class _PlanOption extends StatelessWidget {
  const _PlanOption({
    required this.name,
    required this.reach,
    required this.features,
    required this.current,
    required this.saving,
    required this.onChoose,
  });

  final String name;
  final String reach;
  final List<String> features;
  final bool current;
  final bool saving;
  final VoidCallback? onChoose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: current ? AppTheme.accentColor : const Color(0xFFE8EAF0), width: current ? 1.6 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            fontFamily: 'Jakarta', fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                    const SizedBox(height: 2),
                    Text(tr('{0} · Gratis', [reach]),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.accentDeep)),
                  ],
                ),
              ),
              if (current)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(color: AppTheme.accentSoft, borderRadius: BorderRadius.circular(999)),
                  child: Text(tr('Tu plan'),
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.accentDeep)),
                )
              else
                SizedBox(
                  height: 40,
                  child: ElevatedButton(
                    onPressed: onChoose,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(96, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                    ),
                    child: saving
                        ? const SizedBox(
                            width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                        : Text(tr('Elegir')),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(features.join(' · '),
              style: const TextStyle(fontSize: 13, height: 1.45, color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}
