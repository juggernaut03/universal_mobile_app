// Food domain entities. Pure Dart: no Flutter, no JSON. Parsing lives in
// data/food_json.dart.

enum FoodType { veg, nonVeg, egg }

final class Cuisine {
  const Cuisine({required this.id, required this.name, this.imageUrl = ''});

  final String id;
  final String name;
  final String imageUrl;
}

/// One outlet of the tenant's restaurant brand (a food tenant is one brand
/// with several outlets, like a retail tenant with several stores). On the
/// backend this is a Store with vertical 'food'.
final class Restaurant {
  const Restaurant({
    required this.storeCode,
    required this.name,
    this.brandName = '',
    this.address = '',
    this.logoUrl = '',
    this.coverUrl = '',
    this.cuisineNames = const [],
    this.costForTwo,
    this.prepTimeMin,
    this.vegOnly = false,
    this.isOpen = true,
    this.ratingAvg,
    this.ratingCount = 0,
    this.minOrderAmount = 0,
    this.packagingFee = 0,
    this.gstPct = 0,
  });

  final String storeCode;
  /// Outlet name, e.g. "Udupi Tiffin House - FC Road".
  final String name;

  /// The brand, e.g. "Udupi Tiffin House" (the tenant's app name).
  final String brandName;
  final String address;
  final String logoUrl;
  final String coverUrl;
  final List<String> cuisineNames;
  final num? costForTwo;
  final int? prepTimeMin;
  final bool vegOnly;
  final bool isOpen;
  final double? ratingAvg;
  final int ratingCount;
  final num minOrderAmount;
  final num packagingFee;
  final num gstPct;
}

final class AddonOption {
  const AddonOption({
    required this.id,
    required this.name,
    this.price = 0,
    this.foodType = FoodType.veg,
    this.isAvailable = true,
  });

  final String id;
  final String name;
  final num price;
  final FoodType foodType;
  final bool isAvailable;
}

final class AddonGroup {
  const AddonGroup({
    required this.id,
    required this.name,
    required this.options,
    this.minSelect = 0,
    this.maxSelect = 1,
  });

  final String id;
  final String name;
  final int minSelect;
  final int maxSelect;
  final List<AddonOption> options;

  bool get isRequired => minSelect > 0;
  bool get isSingleChoice => maxSelect == 1;

  /// "Required · choose 1", "Optional · up to 3", ...
  String get rule {
    if (minSelect == 0) return maxSelect == 1 ? 'Optional · choose 1' : 'Optional · up to $maxSelect';
    if (minSelect == maxSelect) return 'Required · choose $minSelect';
    return 'Required · choose $minSelect to $maxSelect';
  }
}

/// A dish as sold at one outlet: price and availability are that outlet's.
final class MenuItem {
  const MenuItem({
    required this.itemCode,
    required this.name,
    required this.menuCategoryId,
    required this.foodType,
    required this.price,
    this.description = '',
    this.imageUrl = '',
    this.mrp,
    this.isBestseller = false,
    this.isAvailable = true,
    this.addonGroupIds = const [],
  });

  final String itemCode;
  final String name;
  final String description;
  final String imageUrl;
  final String menuCategoryId;
  final FoodType foodType;
  final num price;
  final num? mrp;
  final bool isBestseller;
  final bool isAvailable;
  final List<String> addonGroupIds;

  bool get isCustomisable => addonGroupIds.isNotEmpty;
}

final class MenuCategory {
  const MenuCategory({required this.id, required this.name, required this.items});

  final String id;
  final String name;
  final List<MenuItem> items;
}

final class RestaurantMenu {
  const RestaurantMenu({
    required this.restaurant,
    required this.categories,
    required this.addonGroups,
  });

  final Restaurant restaurant;
  final List<MenuCategory> categories;
  final Map<String, AddonGroup> addonGroups;

  List<AddonGroup> groupsFor(MenuItem item) =>
      [for (final id in item.addonGroupIds) if (addonGroups[id] != null) addonGroups[id]!];
}
