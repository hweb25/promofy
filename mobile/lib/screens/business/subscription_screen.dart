import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../providers/business_provider.dart';

/// "Tu plan": what the store's current package includes. Read-only on purpose:
/// plans aren't sold inside the app (Google Play / App Store payment rules),
/// so there are no prices, buy buttons or links to a payment page here.
class SubscriptionScreen extends ConsumerWidget {
  const SubscriptionScreen({super.key});

  // Same packages and reach as web-dashboard/src/lib/plans.ts.
  static const _plans = {
    'free': (
      'Local',
      '2 km a la redonda',
      ['Avisos a 2 km de tu negocio', '1 promoción activa', 'Estadísticas básicas', 'Validación con código QR'],
    ),
    'premium': (
      'Zona',
      '5 km a la redonda',
      [
        'Avisos a 5 km de tu negocio',
        'Hasta 3 promociones activas',
        'Estadísticas avanzadas',
        'Validación con código QR',
        'Soporte prioritario',
      ],
    ),
    'gold': (
      'Ciudad',
      'Toda tu ciudad',
      [
        'Avisos en toda tu ciudad',
        'Promociones ilimitadas',
        'Estadísticas completas',
        'Mejor posición en el listado',
        'Validación con código QR',
      ],
    ),
    'state': (
      'Estado',
      'Todo tu estado',
      [
        'Avisos en todo tu estado',
        'Promociones ilimitadas',
        'Estadísticas completas',
        'Primer lugar en el listado',
        'Asesor dedicado',
      ],
    ),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final business = ref.watch(myBusinessProvider);
    final tier = business.valueOrNull?.subscriptionTier ?? 'free';
    final (name, reach, features) = _plans[tier] ?? _plans['free']!;

    return Scaffold(
      appBar: AppBar(title: const Text('Tu plan')),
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
              boxShadow: [
                BoxShadow(color: AppTheme.accentColor.withOpacity(0.25), blurRadius: 24, offset: const Offset(0, 10)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text('PLAN ACTUAL',
                      style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
                ),
                const SizedBox(height: 14),
                Text(name,
                    style: const TextStyle(
                        fontFamily: 'Jakarta', color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.radar_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 6),
                    Text('Alcance: $reach',
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('Incluye',
              style: TextStyle(fontFamily: 'Jakarta', fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppTheme.softShadow,
            ),
            child: Column(
              children: [
                for (final f in features)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_rounded, size: 20, color: AppTheme.accentColor),
                        const SizedBox(width: 12),
                        Expanded(child: Text(f, style: const TextStyle(fontSize: 14))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppTheme.inputFill, borderRadius: BorderRadius.circular(16)),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 20, color: AppTheme.textSecondary),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'El alcance es la distancia desde tu negocio a la que las personas reciben el aviso de tus '
                    'ofertas. Se aplica a todas tus promociones activas.',
                    style: TextStyle(color: AppTheme.textSecondary, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
