import 'entities.dart';

/// Where the food module reads its catalog from.
abstract interface class FoodRepository {
  /// One outlet's menu: the outlet, its categories with items at that
  /// outlet's prices and availability, and the add-on groups they use.
  Future<RestaurantMenu> getMenu(String storeCode);
}
