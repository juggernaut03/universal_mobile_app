// JSON -> entity parsing. Field names follow the backend models
// (Universal_Ecommerce_API: models/Store.js food fields, Cuisine, MenuCategory,
// MenuItem, AddonGroup). Every read is defensive: a missing or oddly typed
// field falls back to a safe default instead of throwing.

import '../domain/entities.dart';

String _str(dynamic v) => v == null ? '' : v.toString().trim();

num? _num(dynamic v) {
  if (v is num) return v;
  if (v is String) return num.tryParse(v.trim());
  if (v is Map && v[r'$numberDecimal'] != null) return num.tryParse(v[r'$numberDecimal'].toString());
  return null;
}

bool _bool(dynamic v, {bool fallback = false}) {
  if (v is bool) return v;
  if (v is String) return v.toLowerCase() == 'true' || v.toLowerCase() == 'yes';
  return fallback;
}

List<Map<String, dynamic>> _maps(dynamic v) =>
    v is List ? v.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList() : const [];

FoodType parseFoodType(dynamic v) {
  switch (_str(v)) {
    case 'non_veg':
      return FoodType.nonVeg;
    case 'egg':
      return FoodType.egg;
    default:
      return FoodType.veg;
  }
}

Cuisine cuisineFromJson(Map<String, dynamic> json) => Cuisine(
      id: _str(json['cuisine_id']),
      name: _str(json['name']),
      imageUrl: _str(json['image_link']),
    );

Restaurant restaurantFromJson(Map<String, dynamic> json) {
  final cuisines = _maps(json['cuisines']).map((c) => _str(c['name'])).where((n) => n.isNotEmpty).toList();
  final names = json['cuisine_names'] is List
      ? (json['cuisine_names'] as List).map(_str).where((n) => n.isNotEmpty).toList()
      : cuisines;
  return Restaurant(
    storeCode: _str(json['store_code']),
    name: _str(json['mobile_outlet_name']).isNotEmpty ? _str(json['mobile_outlet_name']) : _str(json['name']),
    brandName: _str(json['brand_name']),
    address: _str(json['store_address']),
    logoUrl: _str(json['logo_url']),
    coverUrl: _str(json['cover_url']),
    cuisineNames: names,
    costForTwo: _num(json['cost_for_two']),
    prepTimeMin: _num(json['prep_time_min'])?.toInt(),
    vegOnly: _bool(json['veg_only']),
    // The server works out open/closed from hours and the kitchen switch.
    isOpen: _bool(json['is_open'], fallback: true),
    ratingAvg: _num(json['rating_avg'])?.toDouble(),
    ratingCount: _num(json['rating_count'])?.toInt() ?? 0,
    minOrderAmount: _num(json['min_order_amount']) ?? 0,
    packagingFee: _num(json['package_fee']) ?? 0,
    gstPct: _num(json['gst_pct']) ?? 0,
  );
}

AddonGroup addonGroupFromJson(Map<String, dynamic> json) => AddonGroup(
      id: _str(json['group_id']),
      name: _str(json['name']),
      minSelect: _num(json['min_select'])?.toInt() ?? 0,
      maxSelect: _num(json['max_select'])?.toInt() ?? 1,
      options: [
        for (final o in _maps(json['options']))
          AddonOption(
            id: _str(o['_id']).isNotEmpty ? _str(o['_id']) : _str(o['name']),
            name: _str(o['name']),
            price: _num(o['price']) ?? 0,
            foodType: parseFoodType(o['food_type']),
            isAvailable: _bool(o['is_available'], fallback: true),
          ),
      ],
    );

/// A menu item priced for [storeCode]. Accepts either the flattened shape the
/// public menu endpoint returns (price/mrp/is_available on the item) or the
/// raw admin shape with a stores[] list. Returns null when the item is not
/// sold at that outlet.
MenuItem? menuItemFromJson(Map<String, dynamic> json, {required String storeCode}) {
  num? price = _num(json['price']);
  num? mrp = _num(json['mrp']);
  bool available = _bool(json['is_available'], fallback: true);

  if (price == null) {
    final listing = _maps(json['stores']).where((s) => _str(s['store_code']) == storeCode).firstOrNull;
    if (listing == null) return null;
    price = _num(listing['price']);
    mrp = _num(listing['mrp']);
    available = _bool(listing['is_available'], fallback: true);
  }
  if (price == null) return null;

  return MenuItem(
    itemCode: _str(json['item_code']),
    name: _str(json['name']),
    description: _str(json['description']),
    imageUrl: _str(json['image']),
    menuCategoryId: _str(json['menu_category_id']),
    foodType: parseFoodType(json['food_type']),
    price: price,
    mrp: mrp,
    isBestseller: _bool(json['is_bestseller']),
    isAvailable: available,
    addonGroupIds: json['addon_group_ids'] is List
        ? (json['addon_group_ids'] as List).map(_str).where((s) => s.isNotEmpty).toList()
        : const [],
  );
}

RestaurantMenu restaurantMenuFromJson(Map<String, dynamic> json) {
  final restaurant = restaurantFromJson(Map<String, dynamic>.from(json['restaurant'] as Map? ?? const {}));
  final groups = {for (final g in _maps(json['addon_groups']).map(addonGroupFromJson)) g.id: g};
  final categories = <MenuCategory>[];
  for (final c in _maps(json['categories'])) {
    final items = [
      for (final i in _maps(c['items']))
        if (menuItemFromJson(i, storeCode: restaurant.storeCode) case final item?) item,
    ];
    if (items.isEmpty) continue;
    categories.add(MenuCategory(id: _str(c['menu_category_id']), name: _str(c['name']), items: items));
  }
  return RestaurantMenu(restaurant: restaurant, categories: categories, addonGroups: groups);
}
