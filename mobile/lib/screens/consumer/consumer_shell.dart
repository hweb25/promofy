import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../config/theme.dart';
import '../../widgets/soft_ui.dart';

class ConsumerShell extends StatelessWidget {
  final Widget child;
  const ConsumerShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: child,
      bottomNavigationBar: const _FloatingNavBar(),
    );
  }
}

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar();

  static const _items = [
    _NavItemData(icon: Icons.home_rounded, outlinedIcon: Icons.home_outlined, label: 'Inicio', route: '/consumer'),
    _NavItemData(
        icon: Icons.explore_rounded, outlinedIcon: Icons.explore_outlined, label: 'Explorar', route: '/consumer/map'),
    _NavItemData(
        icon: Icons.local_offer_rounded,
        outlinedIcon: Icons.local_offer_outlined,
        label: 'Ofertas',
        route: '/consumer/promotions'),
    _NavItemData(
        icon: Icons.confirmation_number_rounded,
        outlinedIcon: Icons.confirmation_number_outlined,
        label: 'Cupones',
        route: '/consumer/coupons'),
    _NavItemData(
        icon: Icons.person_rounded,
        outlinedIcon: Icons.person_outline_rounded,
        label: 'Perfil',
        route: '/consumer/profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    return ColoredBox(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 4, 14, 12),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(0xFFEDEFF2)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF111215).withOpacity(0.08),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _items.map((item) {
              final selected = location == item.route;
              return _NavItemWidget(
                item: item,
                isSelected: selected,
                onTap: () {
                  if (!selected) HapticFeedback.selectionClick();
                  context.go(item.route);
                },
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class _NavItemData {
  final IconData icon;
  final IconData outlinedIcon;
  final String label;
  final String route;

  const _NavItemData({
    required this.icon,
    required this.outlinedIcon,
    required this.label,
    required this.route,
  });
}

class _NavItemWidget extends StatelessWidget {
  final _NavItemData item;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItemWidget({required this.item, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        height: 50,
        padding: EdgeInsets.symmetric(horizontal: isSelected ? 14 : 11),
        decoration: BoxDecoration(
          gradient: isSelected ? Soft.brandGradient : null,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected ? Soft.brandGlow : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? item.icon : item.outlinedIcon,
              size: 22,
              color: isSelected ? Colors.white : AppTheme.textLight,
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: isSelected
                  ? Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        item.label,
                        style: const TextStyle(
                          fontFamily: 'Jakarta',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
