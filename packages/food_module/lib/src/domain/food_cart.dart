import 'entities.dart';

/// One chosen add-on option, with the group it belongs to.
final class SelectedAddon {
  const SelectedAddon({
    required this.groupId,
    required this.groupName,
    required this.option,
  });

  final String groupId;
  final String groupName;
  final AddonOption option;
}

/// A cart line: one item with one particular set of add-ons. The same dish
/// with different add-ons is a different line.
final class FoodCartLine {
  const FoodCartLine({
    required this.item,
    required this.addons,
    required this.quantity,
    this.instructions = '',
  });

  final MenuItem item;
  final List<SelectedAddon> addons;
  final int quantity;
  final String instructions;

  /// Identifies the item + add-on combination, so adding the same
  /// combination again increases the quantity instead of adding a line.
  String get key {
    final optionIds = addons.map((a) => '${a.groupId}:${a.option.id}').toList()..sort();
    return '${item.itemCode}|${optionIds.join(',')}';
  }

  num get unitPrice => item.price + addons.fold<num>(0, (sum, a) => sum + a.option.price);
  num get lineTotal => unitPrice * quantity;

  String get addonSummary => addons.map((a) => a.option.name).join(', ');

  FoodCartLine copyWith({int? quantity}) => FoodCartLine(
        item: item,
        addons: addons,
        quantity: quantity ?? this.quantity,
        instructions: instructions,
      );
}

/// Thrown when an item from a second restaurant is added. The UI asks the
/// customer whether to clear the cart and start a new one.
final class DifferentRestaurantException implements Exception {
  const DifferentRestaurantException(this.currentRestaurant);

  final Restaurant currentRestaurant;
}

/// Thrown when the chosen add-ons break a group's min/max rule.
final class AddonSelectionException implements Exception {
  const AddonSelectionException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The food cart. Immutable; every change returns a new cart. Holds items
/// from exactly one restaurant.
///
/// Prices here are for display. The server recomputes every price when the
/// order is placed and never trusts the app's totals.
final class FoodCart {
  const FoodCart({this.restaurant, this.lines = const []});

  static const empty = FoodCart();

  final Restaurant? restaurant;
  final List<FoodCartLine> lines;

  bool get isEmpty => lines.isEmpty;
  int get itemCount => lines.fold(0, (sum, l) => sum + l.quantity);
  num get itemTotal => lines.fold<num>(0, (sum, l) => sum + l.lineTotal);
  num get packagingFee => isEmpty ? 0 : (restaurant?.packagingFee ?? 0);
  num get gst => isEmpty ? 0 : _round2((itemTotal + packagingFee) * (restaurant?.gstPct ?? 0) / 100);
  num get total => _round2(itemTotal + packagingFee + gst);

  /// How much more is needed to reach the restaurant's minimum order, or 0.
  num get shortOfMinimum {
    final minimum = restaurant?.minOrderAmount ?? 0;
    return itemTotal >= minimum ? 0 : minimum - itemTotal;
  }

  int quantityOf(String itemCode) =>
      lines.where((l) => l.item.itemCode == itemCode).fold(0, (sum, l) => sum + l.quantity);

  /// Add [quantity] of [item] with [addons] from [from].
  ///
  /// Throws [DifferentRestaurantException] when the cart already holds
  /// another restaurant's items, and [AddonSelectionException] when the
  /// add-ons break a group's rule.
  FoodCart add({
    required Restaurant from,
    required MenuItem item,
    required List<AddonGroup> groups,
    List<SelectedAddon> addons = const [],
    int quantity = 1,
  }) {
    if (!isEmpty && restaurant != null && restaurant!.storeCode != from.storeCode) {
      throw DifferentRestaurantException(restaurant!);
    }
    validateAddons(groups, addons);

    final line = FoodCartLine(item: item, addons: addons, quantity: quantity);
    final index = lines.indexWhere((l) => l.key == line.key);
    final updated = [...lines];
    if (index >= 0) {
      updated[index] = updated[index].copyWith(quantity: updated[index].quantity + quantity);
    } else {
      updated.add(line);
    }
    return FoodCart(restaurant: from, lines: updated);
  }

  /// Change a line's quantity; 0 removes it. An empty cart forgets its
  /// restaurant.
  FoodCart setQuantity(String lineKey, int quantity) {
    final updated = <FoodCartLine>[
      for (final l in lines)
        if (l.key != lineKey) l else if (quantity > 0) l.copyWith(quantity: quantity),
    ];
    return updated.isEmpty ? FoodCart.empty : FoodCart(restaurant: restaurant, lines: updated);
  }

  /// Remove one of [itemCode], taking it from the most recently added line.
  FoodCart removeOne(String itemCode) {
    final index = lines.lastIndexWhere((l) => l.item.itemCode == itemCode);
    if (index < 0) return this;
    return setQuantity(lines[index].key, lines[index].quantity - 1);
  }

  /// Checks [addons] against each group's min/max rule and that every chosen
  /// option belongs to one of [groups].
  static void validateAddons(List<AddonGroup> groups, List<SelectedAddon> addons) {
    for (final group in groups) {
      final count = addons.where((a) => a.groupId == group.id).length;
      if (count < group.minSelect) {
        throw AddonSelectionException('Please choose at least ${group.minSelect} for "${group.name}"');
      }
      if (count > group.maxSelect) {
        throw AddonSelectionException('Choose at most ${group.maxSelect} for "${group.name}"');
      }
    }
    final groupIds = groups.map((g) => g.id).toSet();
    for (final addon in addons) {
      if (!groupIds.contains(addon.groupId)) {
        throw AddonSelectionException('"${addon.option.name}" is not offered with this item');
      }
    }
  }

  static num _round2(num value) => (value * 100).round() / 100;
}
