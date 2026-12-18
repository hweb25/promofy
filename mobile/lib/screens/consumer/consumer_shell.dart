import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../config/theme.dart';
import '../../services/app_mode.dart';
import '../../widgets/soft_ui.dart';
import 'package:promofy/config/i18n.dart';

class ConsumerShell extends StatelessWidget {
  final Widget child;
  const ConsumerShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    AppMode.remember('consumer');
    return Scaffold(
      backgroundColor: Colors.white,
      body: child,
      bottomNavigationBar: const _FloatingNavBar(),
    );
  }
}

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar();

  static List<_NavItemData> get _items => [
    _NavItemData(icon: Icons.home_rounded, outlinedIcon: Icons.home_outlined, label: tr('Inicio'), route: '/consumer'),
    _NavItemData(
        icon: Icons.explore_rounded, outlinedIcon: Icons.explore_outlined, label: tr('Explorar'), route: '/consumer/map'),
    _NavItemData(
        icon: Icons.local_offer_rounded,
        outlinedIcon: Icons.local_offer_outlined,
        label: tr('Ofertas'),
        route: '/consumer/promotions'),
    _NavItemData(
        icon: Icons.confirmation_number_rounded,
        outlinedIcon: Icons.confirmation_number_outlined,
        label: tr('Cupones'),
        route: '/consumer/coupons'),
    _NavItemData(
        icon: Icons.person_rounded,
        outlinedIcon: Icons.person_outline_rounded,
        label: tr('Perfil'),
        route: '/consumer/profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Soft.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: _items.map((item) {
              final selected = location == item.route;
              return Expanded(
                child: _NavItemWidget(
                  item: item,
                  isSelected: selected,
                  onTap: () {
                    if (!selected) HapticFeedback.selectionClick();
                    context.go(item.route);
                  },
                ),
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
    final color = isSelected ? AppTheme.primaryColor : const Color(0xFF8E929C);
    return Semantics(
      selected: isSelected,
      button: true,
      label: item.label,
      child: InkResponse(
        onTap: onTap,
        radius: 32,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(isSelected ? item.icon : item.outlinedIcon, size: 24, color: color),
            const SizedBox(height: 3),
            Text(
              item.label,
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Jakarta',
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
