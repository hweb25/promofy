import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../providers/business_provider.dart';

class SubscriptionScreen extends ConsumerWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final business = ref.watch(myBusinessProvider);
    final currentTier = business.valueOrNull?.subscriptionTier ?? 'free';

    return Scaffold(
      appBar: AppBar(title: const Text('Suscripción')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Elige tu plan', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text(
              'Llega más lejos y atrae más clientes',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
            ),
            const SizedBox(height: 24),

            // Same packages, prices and reach as the web (web-dashboard/src/lib/plans.ts).
            _PlanCard(
              tier: 'free',
              name: 'Local',
              price: 'Gratis',
              priceSubtitle: 'para siempre',
              radius: '2 km',
              features: [
                'Notificaciones a 2 km a la redonda',
                '1 promoción activa',
                'Estadísticas básicas',
                'Validación con código QR',
              ],
              isCurrentPlan: currentTier == 'free',
              color: AppTheme.textSecondary,
              onSelect: () => ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Para volver a Local, cancela tu plan desde el panel web.',
                      style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w500)),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _PlanCard(
              tier: 'premium',
              name: 'Zona',
              price: '\$19',
              priceSubtitle: 'USD/mes',
              radius: '5 km',
              features: [
                'Notificaciones a 5 km a la redonda',
                'Hasta 3 promociones activas',
                'Estadísticas avanzadas y ROI',
                'Validación con código QR',
                'Soporte prioritario',
              ],
              isCurrentPlan: currentTier == 'premium',
              isPopular: true,
              color: AppTheme.primaryColor,
              onSelect: () => _showUpgradeDialog(context, 'Zona'),
            ),
            const SizedBox(height: 16),
            _PlanCard(
              tier: 'gold',
              name: 'Ciudad',
              price: '\$49',
              priceSubtitle: 'USD/mes',
              radius: 'Toda tu ciudad',
              features: [
                'Notificaciones a toda tu ciudad',
                'Promociones ilimitadas',
                'Estadísticas completas',
                'Primeros lugares en el listado',
                'Validación con código QR',
              ],
              isCurrentPlan: currentTier == 'gold',
              color: const Color(0xFFE0A100),
              onSelect: () => _showUpgradeDialog(context, 'Ciudad'),
            ),
            const SizedBox(height: 16),
            _PlanCard(
              tier: 'state',
              name: 'Estado',
              price: '\$99',
              priceSubtitle: 'USD/mes',
              radius: 'Todo tu estado',
              features: [
                'Notificaciones a todo tu estado',
                'Promociones ilimitadas',
                'Estadísticas completas',
                'Primer lugar en el listado',
                'Asesor dedicado',
              ],
              isCurrentPlan: currentTier == 'state',
              color: const Color(0xFF1A45B5),
              onSelect: () => _showUpgradeDialog(context, 'Estado'),
            ),
            const SizedBox(height: 32),

            // FAQ
            const Text('Preguntas frecuentes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _FaqItem(
              question: '¿Puedo cambiar de plan cuando quiera?',
              answer: '¡Sí! Puedes subir o bajar de plan en cualquier momento. Los cambios aplican de inmediato.',
            ),
            _FaqItem(
              question: '¿Cómo se cobra?',
              answer: 'Se cobra cada mes con Stripe. Cancela cuando quieras, sin cargos ocultos.',
            ),
            _FaqItem(
              question: '¿Qué es el radio de alcance?',
              answer:
                  'Es la distancia desde tu negocio a la que los clientes reciben alertas. Más radio = más alcance.',
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showUpgradeDialog(BuildContext context, String plan) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Cambiar a $plan'),
        content: Text('Te llevaremos a Stripe para completar el pago del plan $plan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              // TODO: Redirect to Stripe checkout
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('¡El pago con Stripe llega pronto!')),
              );
            },
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final String tier, name, price, priceSubtitle, radius;
  final List<String> features;
  final bool isCurrentPlan, isPopular;
  final Color color;
  final VoidCallback onSelect;

  const _PlanCard({
    required this.tier,
    required this.name,
    required this.price,
    required this.priceSubtitle,
    required this.radius,
    required this.features,
    required this.isCurrentPlan,
    this.isPopular = false,
    required this.color,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isCurrentPlan ? color : AppTheme.dividerColor,
          width: isCurrentPlan ? 2 : 1,
        ),
        boxShadow: isPopular
            ? [BoxShadow(color: color.withOpacity(0.25), blurRadius: 24, offset: const Offset(0, 10))]
            : AppTheme.softShadow,
      ),
      child: Column(
        children: [
          if (isPopular)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(23)),
              ),
              child: const Text(
                'MÁS POPULAR',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(name, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
                    const Spacer(),
                    if (isCurrentPlan)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child:
                            Text('ACTUAL', style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 11)),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(price, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 4),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(priceSubtitle, style: const TextStyle(color: AppTheme.textSecondary)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('Alcance: $radius', style: TextStyle(color: color, fontWeight: FontWeight.w500)),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),
                ...features.map((f) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, size: 20, color: color),
                          const SizedBox(width: 12),
                          Expanded(child: Text(f, style: const TextStyle(fontSize: 14))),
                        ],
                      ),
                    )),
                const SizedBox(height: 16),
                if (!isCurrentPlan)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: onSelect,
                      style: ElevatedButton.styleFrom(backgroundColor: color),
                      child: Text(tier == 'free' ? 'Bajar de plan' : 'Cambiar a $name'),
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

class _FaqItem extends StatefulWidget {
  final String question, answer;
  const _FaqItem({required this.question, required this.answer});

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.inputFill,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(widget.question, style: const TextStyle(fontWeight: FontWeight.w600))),
                Icon(_expanded ? Icons.expand_less : Icons.expand_more),
              ],
            ),
            if (_expanded) ...[
              const SizedBox(height: 8),
              Text(widget.answer, style: const TextStyle(color: AppTheme.textSecondary)),
            ],
          ],
        ),
      ),
    );
  }
}
