import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/gamification.dart';
import 'soft_ui.dart';
import 'package:promofy/config/i18n.dart';

const _blue = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF3B78FF), Color(0xFF2F6BFF), Color(0xFF1A45B5)],
);

const _txt = TextStyle(fontFamily: 'Jakarta', color: Colors.white);

/// Blue card with the customer's level, points and progress to the next level.
class LevelCard extends StatelessWidget {
  final Gamification g;
  final bool compact;
  const LevelCard({super.key, required this.g, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final next = g.next;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        showPointsSheet(context, g);
      },
      child: Container(
        padding: EdgeInsets.all(compact ? 14 : 18),
        decoration: BoxDecoration(
          gradient: _blue,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: const Color(0xFF2F6BFF).withOpacity(0.28), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: compact ? 36 : 44,
                  height: compact ? 36 : 44,
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), shape: BoxShape.circle),
                  child: Icon(g.level.icon, color: Colors.white, size: compact ? 20 : 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('Nivel {0}', ['${g.level.index + 1}']),
                          style: _txt.copyWith(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.white70)),
                      Text(g.level.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _txt.copyWith(fontSize: compact ? 16 : 18, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${g.points}', style: _txt.copyWith(fontSize: compact ? 20 : 24, fontWeight: FontWeight.w700, height: 1.1)),
                    Text(tr('puntos'), style: _txt.copyWith(fontSize: 12, color: Colors.white70)),
                  ],
                ),
              ],
            ),
            SizedBox(height: compact ? 12 : 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: g.progress),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => LinearProgressIndicator(
                  value: v,
                  minHeight: 8,
                  backgroundColor: Colors.white.withOpacity(0.22),
                  valueColor: const AlwaysStoppedAnimation(Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    next == null
                        ? tr('¡Llegaste al nivel máximo!')
                        : tr('Te faltan {0} pts para {1}', ['${g.toNext}', next.name]),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _txt.copyWith(fontSize: 12.5, color: Colors.white.withOpacity(0.9)),
                  ),
                ),
                if (g.streakWeeks > 0) _StreakChip(weeks: g.streakWeeks),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StreakChip extends StatelessWidget {
  final int weeks;
  const _StreakChip({required this.weeks});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsetsDirectional.only(start: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.local_fire_department_rounded, size: 14, color: Color(0xFFFFC56B)),
          const SizedBox(width: 4),
          Text(weeks == 1 ? tr('1 semana') : tr('{0} semanas', ['$weeks']),
              style: _txt.copyWith(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Grid of badges: earned ones in blue, the rest grey with their progress.
class BadgesGrid extends StatelessWidget {
  final Gamification g;
  const BadgesGrid({super.key, required this.g});

  @override
  Widget build(BuildContext context) {
    final badges = g.badges;
    return LayoutBuilder(builder: (context, c) {
      const gap = 10.0;
      final w = (c.maxWidth - gap * 2) / 3;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (var i = 0; i < badges.length; i++)
            SizedBox(width: w, child: _BadgeTile(b: badges[i]))
                .animate()
                .fadeIn(delay: (40 * i).ms, duration: 250.ms)
                .scale(begin: const Offset(0.94, 0.94), curve: Curves.easeOut),
        ],
      );
    });
  }
}

class _BadgeTile extends StatelessWidget {
  final Achievement b;
  const _BadgeTile({required this.b});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              b.earned ? tr('¡Logro conseguido! {0}', [b.title]) : '${b.hint} · ${b.progress.clamp(0, b.goal)}/${b.goal}',
              style: const TextStyle(fontFamily: 'Jakarta'),
            ),
          ));
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
        decoration: BoxDecoration(
          color: b.earned ? Soft.skyTile : Colors.white,
          border: Border.all(color: b.earned ? const Color(0xFFCFDDFF) : Soft.line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            SizedBox(
              width: 48,
              height: 48,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (!b.earned)
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: CircularProgressIndicator(
                        value: b.ratio,
                        strokeWidth: 3,
                        backgroundColor: Soft.greyTile,
                        valueColor: const AlwaysStoppedAnimation(Soft.accent),
                      ),
                    ),
                  Container(
                    width: b.earned ? 48 : 38,
                    height: b.earned ? 48 : 38,
                    decoration: BoxDecoration(
                      gradient: b.earned ? _blue : null,
                      color: b.earned ? null : Soft.greyTile,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(b.icon, size: b.earned ? 24 : 19, color: b.earned ? Colors.white : Soft.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(b.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontFamily: 'Jakarta',
                    fontSize: 12,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: b.earned ? Soft.ink : const Color(0xFF6B7080))),
            const SizedBox(height: 2),
            Text(b.earned ? tr('Conseguido') : '${b.progress.clamp(0, b.goal)}/${b.goal}',
                style: TextStyle(
                    fontFamily: 'Jakarta',
                    fontSize: 11,
                    color: b.earned ? Soft.accent : Soft.muted,
                    fontWeight: b.earned ? FontWeight.w600 : FontWeight.w400)),
          ],
        ),
      ),
    );
  }
}

/// How points work, and the levels.
void showPointsSheet(BuildContext context, Gamification g) {
  final rows = <(IconData, String, int)>[
    (Icons.bookmark_added_outlined, tr('Guardar un cupón'), Points.claim),
    (Icons.qr_code_2_rounded, tr('Usar un cupón en el negocio'), Points.redeem),
    (Icons.storefront_outlined, tr('Primer cupón en un negocio nuevo'), Points.newPlace),
    (Icons.shopping_bag_outlined, tr('Pedido recibido o cita atendida'), Points.order),
    (Icons.verified_outlined, tr('Cada sello de lealtad'), Points.stamp),
    (Icons.local_fire_department_outlined, tr('Cada semana de racha'), Points.streakWeek),
    (Icons.favorite_border_rounded, tr('Guardar una oferta en favoritos'), Points.favorite),
  ];
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Center(
              child: Container(
                  width: 36, height: 4, decoration: BoxDecoration(color: Soft.line, borderRadius: BorderRadius.circular(99))),
            ),
            const SizedBox(height: 16),
            Text(tr('Cómo ganar puntos'), style: Soft.section),
            const SizedBox(height: 4),
            Text(tr('Sube de nivel usando Promofy en tu día a día.'),
                style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13.5, color: Color(0xFF6B7080))),
            const SizedBox(height: 12),
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(color: Soft.skyTile, shape: BoxShape.circle),
                      child: Icon(r.$1, size: 19, color: Soft.accent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(r.$2,
                            style: const TextStyle(fontFamily: 'Jakarta', fontSize: 14, color: Soft.ink))),
                    Text('+${r.$3}',
                        style: const TextStyle(
                            fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w700, color: Soft.accent)),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            Text(tr('Niveles'), style: Soft.section),
            const SizedBox(height: 8),
            for (final l in levels)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: g.points >= l.minPoints ? _blue : null,
                        color: g.points >= l.minPoints ? null : Soft.greyTile,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(l.icon, size: 19, color: g.points >= l.minPoints ? Colors.white : Soft.muted),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(l.name,
                          style: TextStyle(
                              fontFamily: 'Jakarta',
                              fontSize: 14,
                              fontWeight: l.index == g.level.index ? FontWeight.w700 : FontWeight.w500,
                              color: Soft.ink)),
                    ),
                    Text(tr('{0} pts', ['${l.minPoints}']),
                        style: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, color: Soft.muted)),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Celebration when the customer reaches a new level.
Future<void> showLevelUp(BuildContext context, Level level) {
  HapticFeedback.mediumImpact();
  return showDialog(
    context: context,
    barrierColor: Colors.black.withOpacity(0.45),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        decoration: BoxDecoration(gradient: _blue, borderRadius: BorderRadius.circular(24)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.4, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), shape: BoxShape.circle),
                child: Icon(level.icon, size: 44, color: Colors.white),
              ),
            ),
            const SizedBox(height: 18),
            Text(tr('¡Subiste de nivel!'), style: _txt.copyWith(fontSize: 14, color: Colors.white70)),
            const SizedBox(height: 4),
            Text(level.name,
                textAlign: TextAlign.center, style: _txt.copyWith(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text(tr('Sigue usando cupones para desbloquear más logros.'),
                textAlign: TextAlign.center, style: _txt.copyWith(fontSize: 13.5, color: Colors.white.withOpacity(0.9))),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF1A45B5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  textStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700),
                ),
                child: Text(tr('¡Genial!')),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
