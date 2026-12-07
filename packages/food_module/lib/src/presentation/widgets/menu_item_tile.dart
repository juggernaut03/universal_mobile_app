import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities.dart';
import '../../domain/food_cart.dart';
import '../providers.dart';
import 'addon_sheet.dart';
import 'common.dart';

/// One dish in a menu section, with its ADD / − n + control.
class MenuItemTile extends ConsumerWidget {
  const MenuItemTile({super.key, required this.item, required this.menu});

  final MenuItem item;
  final RestaurantMenu menu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = ref.watch(foodCartProvider.select((cart) => cart.quantityOf(item.itemCode)));
    final orderable = item.isAvailable && menu.restaurant.isOpen;
    final discount = _discountPct(item);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Opacity(
              opacity: orderable ? 1 : 0.55,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      FoodTypeMark(item.foodType, size: 15),
                      if (item.isBestseller) ...[
                        const SizedBox(width: 8),
                        const _Badge(label: 'Bestseller', icon: Icons.local_fire_department_rounded),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.name,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: FoodColors.ink, height: 1.25),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: [
                      Text(
                        formatRupees(item.price),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: FoodColors.ink),
                      ),
                      if (discount != null) ...[
                        Text(
                          formatRupees(item.mrp!),
                          style: const TextStyle(
                            color: FoodColors.faint,
                            decoration: TextDecoration.lineThrough,
                            fontSize: 13,
                          ),
                        ),
                        Text('$discount% OFF',
                            style: const TextStyle(color: FoodColors.veg, fontSize: 12, fontWeight: FontWeight.w700)),
                      ],
                    ],
                  ),
                  if (item.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      item.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: FoodColors.muted, fontSize: 13, height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 124,
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.bottomCenter,
                  children: [
                    ColorFiltered(
                      colorFilter: orderable
                          ? const ColorFilter.mode(Colors.transparent, BlendMode.dst)
                          : const ColorFilter.matrix(_greyscale),
                      child: FoodImage(url: item.imageUrl, label: item.name, width: 124, height: 124, radius: 18),
                    ),
                    Positioned(
                      bottom: -16,
                      child: orderable
                          ? FoodQuantityControl(
                              quantity: quantity,
                              onAdd: () => addToFoodCart(context, ref, item, menu),
                              onRemove: () => ref.read(foodCartProvider.notifier).removeOne(item.itemCode),
                            )
                          : _Unavailable(closed: !menu.restaurant.isOpen),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                if (item.isCustomisable && orderable)
                  const Text('Customisable', style: TextStyle(fontSize: 11, color: FoodColors.faint)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact card for the "Bestsellers" carousel.
class BestsellerCard extends ConsumerWidget {
  const BestsellerCard({super.key, required this.item, required this.menu});

  final MenuItem item;
  final RestaurantMenu menu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = ref.watch(foodCartProvider.select((cart) => cart.quantityOf(item.itemCode)));
    final orderable = item.isAvailable && menu.restaurant.isOpen;

    return Container(
      width: 156,
      decoration: BoxDecoration(
        color: FoodColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: FoodColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              FoodImage(url: item.imageUrl, label: item.name, width: 156, height: 112, radius: 20),
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
                  child: FoodTypeMark(item.foodType, size: 12),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: FoodColors.ink)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(formatRupees(item.price),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: FoodColors.ink)),
                    ),
                    if (orderable)
                      FoodQuantityControl(
                        quantity: quantity,
                        compact: true,
                        onAdd: () => addToFoodCart(context, ref, item, menu),
                        onRemove: () => ref.read(foodCartProvider.notifier).removeOne(item.itemCode),
                      )
                    else
                      const Text('Sold out', style: TextStyle(fontSize: 12, color: FoodColors.faint)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ADD pill, or a filled − n + stepper once the dish is in the cart.
class FoodQuantityControl extends StatelessWidget {
  const FoodQuantityControl({
    super.key,
    required this.quantity,
    required this.onAdd,
    required this.onRemove,
    this.compact = false,
  });

  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final width = compact ? 76.0 : 100.0;
    final height = compact ? 32.0 : 38.0;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
      child: quantity == 0
          ? Material(
              key: const ValueKey('add'),
              color: Colors.white,
              elevation: compact ? 0 : 3,
              shadowColor: Colors.black26,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: primary.withValues(alpha: 0.35)),
              ),
              child: InkWell(
                onTap: onAdd,
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: width,
                  height: height,
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('ADD',
                            style: TextStyle(
                                color: primary, fontWeight: FontWeight.w800, letterSpacing: 0.8, fontSize: compact ? 12.5 : 14)),
                        const SizedBox(width: 2),
                        Icon(Icons.add_rounded, size: compact ? 14 : 16, color: primary),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : Material(
              key: const ValueKey('stepper'),
              color: primary,
              elevation: compact ? 0 : 3,
              shadowColor: primary.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: width,
                height: height,
                child: Row(
                  children: [
                    _StepButton(icon: Icons.remove_rounded, tooltip: 'Remove one', onTap: onRemove),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 150),
                        transitionBuilder: (child, a) => SlideTransition(
                          position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a),
                          child: FadeTransition(opacity: a, child: child),
                        ),
                        child: Text('$quantity',
                            key: ValueKey(quantity),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: compact ? 13 : 15)),
                      ),
                    ),
                    _StepButton(icon: Icons.add_rounded, tooltip: 'Add one', onTap: onAdd),
                  ],
                ),
              ),
            ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(width: 30, height: double.infinity, child: Icon(icon, size: 18, color: Colors.white)),
        ),
      );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(6, 2, 8, 2),
        decoration: BoxDecoration(
          color: FoodColors.bestseller.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: FoodColors.bestseller),
            const SizedBox(width: 3),
            Text(label,
                style: const TextStyle(fontSize: 11.5, color: FoodColors.bestseller, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.closed});

  final bool closed;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: FoodColors.hairline),
        ),
        child: Text(closed ? 'Closed' : 'Sold out',
            style: const TextStyle(fontSize: 12.5, color: FoodColors.muted, fontWeight: FontWeight.w700)),
      );
}

const List<double> _greyscale = [
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0, 0, 0, 1, 0,
];

int? _discountPct(MenuItem item) {
  final mrp = item.mrp;
  if (mrp == null || mrp <= item.price || mrp <= 0) return null;
  final pct = ((mrp - item.price) / mrp * 100).round();
  return pct > 0 ? pct : null;
}

/// Add one [item] to the food cart: asks for add-ons when the item has them,
/// and offers to start a new cart when the cart holds another outlet's items.
Future<void> addToFoodCart(BuildContext context, WidgetRef ref, MenuItem item, RestaurantMenu menu) async {
  final groups = menu.groupsFor(item);
  var addons = const <SelectedAddon>[];
  if (groups.isNotEmpty) {
    final chosen = await showAddonSheet(context, item: item, groups: groups);
    if (chosen == null) return;
    addons = chosen;
  }

  final notifier = ref.read(foodCartProvider.notifier);
  try {
    notifier.add(from: menu.restaurant, item: item, groups: groups, addons: addons);
  } on DifferentRestaurantException catch (e) {
    if (!context.mounted) return;
    final replace = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Start a new cart?'),
        content: Text(
          'Your cart has items from ${e.currentRestaurant.name}. '
          'Clear it and add this item from ${menu.restaurant.name}?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Keep cart')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Start new cart')),
        ],
      ),
    );
    if (replace == true) {
      notifier.replaceWith(from: menu.restaurant, item: item, groups: groups, addons: addons);
    }
  } on AddonSelectionException catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
  }
}
