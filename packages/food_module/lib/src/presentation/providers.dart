import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mock_food_repository.dart';
import '../data/remote_food_repository.dart';
import '../domain/entities.dart';
import '../domain/food_cart.dart';
import '../domain/food_repository.dart';
import '../host/food_host.dart';

final foodRepositoryProvider = Provider<FoodRepository>((ref) {
  final host = ref.watch(foodHostProvider);
  return host.useMockData ? MockFoodRepository() : RemoteFoodRepository(host);
});

final restaurantMenuProvider = FutureProvider.autoDispose.family<RestaurantMenu, String>(
  (ref, storeCode) => ref.watch(foodRepositoryProvider).getMenu(storeCode),
);

/// The food cart. Kept for the whole app session (not autoDispose) so it
/// survives moving between the menu, the cart and the grocery side.
///
/// Prices and availability are per outlet, so when the customer switches to
/// a different outlet (new pincode / outlet choice) the cart is emptied
/// rather than carrying the old outlet's prices across.
final foodCartProvider = StateNotifierProvider<FoodCartNotifier, FoodCart>((ref) {
  final notifier = FoodCartNotifier();
  ref.listen<String?>(currentFoodStoreCodeProvider, (previous, next) {
    if (next != null) notifier.keepOnlyOutlet(next);
  });
  return notifier;
});

class FoodCartNotifier extends StateNotifier<FoodCart> {
  FoodCartNotifier() : super(FoodCart.empty);

  /// See [FoodCart.add] for the exceptions this can throw.
  void add({
    required Restaurant from,
    required MenuItem item,
    required List<AddonGroup> groups,
    List<SelectedAddon> addons = const [],
  }) {
    state = state.add(from: from, item: item, groups: groups, addons: addons);
  }

  /// Start a new cart at [from] with this item, dropping the old restaurant's.
  void replaceWith({
    required Restaurant from,
    required MenuItem item,
    required List<AddonGroup> groups,
    List<SelectedAddon> addons = const [],
  }) {
    state = FoodCart.empty.add(from: from, item: item, groups: groups, addons: addons);
  }

  void removeOne(String itemCode) => state = state.removeOne(itemCode);

  void setQuantity(String lineKey, int quantity) => state = state.setQuantity(lineKey, quantity);

  void clear() => state = FoodCart.empty;

  /// Empty the cart if it holds another outlet's items.
  void keepOnlyOutlet(String storeCode) {
    final current = state.restaurant?.storeCode;
    if (current != null && current != storeCode) state = FoodCart.empty;
  }
}
