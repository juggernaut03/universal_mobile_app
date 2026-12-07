import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../domain/entities.dart';

/// "₹240" or "₹240.50".
String formatRupees(num value) {
  final rounded = (value * 100).round() / 100;
  final text = rounded == rounded.roundToDouble() ? rounded.toInt().toString() : rounded.toStringAsFixed(2);
  return '₹$text';
}

/// Neutral colours for the food screens. Brand colour always comes from the
/// tenant's theme (`colorScheme.primary`); these are the greys around it.
abstract final class FoodColors {
  static const background = Color(0xFFF5F5F7);
  static const card = Colors.white;
  static const ink = Color(0xFF16161A);
  static const muted = Color(0xFF6E6E78);
  static const faint = Color(0xFFA3A3AD);
  static const hairline = Color(0xFFECECF0);
  static const veg = Color(0xFF0F8A3B);
  static const nonVeg = Color(0xFFC62828);
  static const egg = Color(0xFFE0A100);
  static const star = Color(0xFF1B8A3E);
  static const bestseller = Color(0xFFE8590C);

  static const softShadow = [
    BoxShadow(color: Color(0x0F000000), blurRadius: 16, offset: Offset(0, 4)),
  ];
}

/// Indian food-labelling mark: green square with a dot for veg, red square
/// with a triangle for non-veg, amber for egg.
class FoodTypeMark extends StatelessWidget {
  const FoodTypeMark(this.type, {super.key, this.size = 16});

  final FoodType type;
  final double size;

  Color get _color => switch (type) {
        FoodType.veg => FoodColors.veg,
        FoodType.nonVeg => FoodColors.nonVeg,
        FoodType.egg => FoodColors.egg,
      };

  String get _label => switch (type) {
        FoodType.veg => 'Vegetarian',
        FoodType.nonVeg => 'Non-vegetarian',
        FoodType.egg => 'Contains egg',
      };

  @override
  Widget build(BuildContext context) {
    final inner = size * 0.5;
    return Semantics(
      label: _label,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          border: Border.all(color: _color, width: 1.4),
          borderRadius: BorderRadius.circular(4),
        ),
        alignment: Alignment.center,
        child: type == FoodType.nonVeg
            ? CustomPaint(size: Size(inner, inner), painter: _TrianglePainter(_color))
            : Container(
                width: inner,
                height: inner,
                decoration: BoxDecoration(color: _color, shape: BoxShape.circle),
              ),
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  _TrianglePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TrianglePainter oldDelegate) => oldDelegate.color != color;
}

/// Network image with a soft, on-brand placeholder when there is no URL or
/// it fails to load.
class FoodImage extends StatelessWidget {
  const FoodImage({
    super.key,
    required this.url,
    required this.label,
    this.width,
    this.height,
    this.radius = 16,
    this.icon,
  });

  final String url;
  final String label;
  final double? width;
  final double? height;
  final double radius;

  /// Placeholder icon; picked from [label] when null.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final placeholder = _Placeholder(label: label, icon: icon ?? foodIconFor(label));
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: url.isEmpty
            ? placeholder
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                fadeInDuration: const Duration(milliseconds: 200),
                placeholder: (_, __) => placeholder,
                errorWidget: (_, __, ___) => placeholder,
              ),
      ),
    );
  }
}

/// A fitting icon for a dish or category name.
IconData foodIconFor(String name) {
  final n = name.toLowerCase();
  bool has(List<String> words) => words.any(n.contains);
  if (has(['coffee', 'tea', 'chai'])) return Icons.coffee_rounded;
  if (has(['soda', 'juice', 'buttermilk', 'lassi', 'shake', 'beverage', 'drink'])) return Icons.local_drink_rounded;
  if (has(['dessert', 'jamun', 'payasam', 'kesari', 'halwa', 'cake', 'ice cream', 'kheer', 'sweet'])) return Icons.icecream_rounded;
  if (has(['pizza'])) return Icons.local_pizza_rounded;
  if (has(['burger'])) return Icons.lunch_dining_rounded;
  if (has(['noodle', 'hakka', 'ramen'])) return Icons.ramen_dining_rounded;
  if (has(['rice', 'biryani', 'pulao', 'bath', 'thali', 'meal'])) return Icons.rice_bowl_rounded;
  if (has(['dosa', 'uttapam', 'paratha', 'naan', 'roti', 'bread'])) return Icons.breakfast_dining_rounded;
  if (has(['idli', 'vada', 'pongal', 'upma', 'poori', 'breakfast'])) return Icons.bakery_dining_rounded;
  if (has(['soup'])) return Icons.soup_kitchen_rounded;
  return Icons.restaurant_rounded;
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    // Warm hue from the name so neighbouring tiles differ, nudged toward the
    // tenant's primary colour so the page still feels on-brand.
    final hue = 18 + (label.codeUnits.fold<int>(0, (a, b) => a + b) * 23) % 40;
    final light = HSLColor.fromAHSL(1, hue.toDouble(), 0.75, 0.93).toColor();
    final deep = HSLColor.fromAHSL(1, hue.toDouble(), 0.62, 0.84).toColor();
    final top = Color.lerp(light, primary, 0.04)!;
    final bottom = Color.lerp(deep, primary, 0.10)!;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [top, bottom]),
      ),
      child: Center(
        child: Icon(icon, color: Color.lerp(bottom, Colors.black, 0.38)!.withValues(alpha: 0.55), size: 34),
      ),
    );
  }
}

/// Grocery | Food pill for hybrid tenants. Used by the food home and by the
/// host app's retail home, so both sides look the same.
class VerticalSwitcher extends StatelessWidget {
  const VerticalSwitcher({
    super.key,
    required this.retailLabel,
    required this.foodLabel,
    required this.foodSelected,
    required this.onRetail,
    required this.onFood,
    this.onDark = false,
  });

  final String retailLabel;
  final String foodLabel;
  final bool foodSelected;
  final VoidCallback onRetail;
  final VoidCallback onFood;

  /// True when drawn on the primary-coloured app bar.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final track = onDark ? Colors.white.withValues(alpha: 0.18) : scheme.primary.withValues(alpha: 0.08);
    final selectedBg = onDark ? Colors.white : scheme.primary;
    final selectedFg = onDark ? scheme.primary : scheme.onPrimary;
    final idleFg = onDark ? Colors.white : scheme.primary;

    Widget segment(String label, IconData icon, bool selected, VoidCallback onTap) => Expanded(
          child: Semantics(
            button: true,
            selected: selected,
            child: InkWell(
              onTap: selected ? null : onTap,
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 36,
                decoration: BoxDecoration(
                  color: selected ? selectedBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 16, color: selected ? selectedFg : idleFg),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                        color: selected ? selectedFg : idleFg,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: track, borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: [
          segment(retailLabel, Icons.shopping_basket_outlined, !foodSelected, onRetail),
          segment(foodLabel, Icons.restaurant_menu, foodSelected, onFood),
        ],
      ),
    );
  }
}

/// Small "4.3 ★" pill.
class RatingPill extends StatelessWidget {
  const RatingPill(this.rating, {super.key});

  final double rating;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: rating >= 4 ? FoodColors.star : const Color(0xFFDB7C00),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: Colors.white, size: 13),
          const SizedBox(width: 2),
          Text(
            rating.toStringAsFixed(1),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// White rounded card used across the food screens.
class FoodCard extends StatelessWidget {
  const FoodCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? FoodColors.card,
          borderRadius: BorderRadius.circular(20),
          boxShadow: color == null ? FoodColors.softShadow : null,
        ),
        child: child,
      );
}
