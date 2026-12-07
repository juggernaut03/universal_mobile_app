import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../host/food_host.dart';
import '../providers.dart';
import '../routes.dart';
import 'common.dart';

/// Tabs of the food app's bottom navigation.
enum FoodTab { menu, cart, orders, account }

/// Bottom navigation for food tenants: Menu · Cart · Orders · Account.
///
/// Menu and Cart are the food module's own screens; Orders and Account open
/// the host app's screens ([FoodHost.ordersPath], [FoodHost.accountPath]).
/// The host can show it on its own screens too (e.g. Account), so a food
/// tenant sees the same bar everywhere.
class FoodBottomNav extends ConsumerWidget {
  const FoodBottomNav({super.key, required this.current});

  final FoodTab current;

  void _open(BuildContext context, FoodHost host, FoodTab tab) {
    if (tab == current) return;
    switch (tab) {
      case FoodTab.menu:
        context.go(FoodRoutePaths.home);
      case FoodTab.cart:
        context.push(FoodRoutePaths.cart);
      case FoodTab.orders:
        context.push(host.ordersPath);
      case FoodTab.account:
        context.go(host.accountPath);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final host = ref.watch(foodHostProvider);
    final cartCount = ref.watch(foodCartProvider.select((c) => c.itemCount));
    final bottom = MediaQuery.paddingOf(context).bottom;

    Widget tab(FoodTab t, IconData icon, IconData activeIcon, String label, {int badge = 0}) => Expanded(
          child: _NavItem(
            icon: icon,
            activeIcon: activeIcon,
            label: label,
            selected: t == current,
            badge: badge,
            onTap: () => _open(context, host, t),
          ),
        );

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: FoodColors.hairline)),
        boxShadow: [BoxShadow(color: Color(0x0D000000), blurRadius: 12, offset: Offset(0, -3))],
      ),
      padding: EdgeInsets.only(bottom: bottom > 0 ? bottom : 8, top: 6),
      child: SizedBox(
        height: 58,
        child: Row(
          children: [
            tab(FoodTab.menu, Icons.restaurant_menu_outlined, Icons.restaurant_menu_rounded, 'Menu'),
            tab(FoodTab.cart, Icons.shopping_bag_outlined, Icons.shopping_bag_rounded, 'Cart', badge: cartCount),
            tab(FoodTab.orders, Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Orders'),
            tab(FoodTab.account, Icons.person_outline_rounded, Icons.person_rounded, 'Account'),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final color = selected ? primary : FoodColors.muted;

    return Semantics(
      button: true,
      selected: selected,
      label: badge > 0 ? '$label, $badge items' : label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              width: selected ? 60 : 44,
              height: 32,
              decoration: BoxDecoration(
                color: selected ? primary.withValues(alpha: 0.12) : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Icon(selected ? activeIcon : icon, color: color, size: 23),
                  if (badge > 0)
                    Positioned(
                      right: selected ? 10 : 2,
                      top: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        constraints: const BoxConstraints(minWidth: 17),
                        decoration: BoxDecoration(
                          color: primary,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Text(
                          badge > 99 ? '99+' : '$badge',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
