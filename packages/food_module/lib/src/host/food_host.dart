import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/food_cart.dart';

/// Everything the food module needs from the app that hosts it.
///
/// The host implements this once, wrapping services it already has (its API
/// client, login session, checkout), and supplies it by overriding
/// [foodHostProvider]. The food module never imports the host app.
abstract interface class FoodHost {
  /// GET an API path such as `/food/restaurants`, relative to the API base
  /// URL. The host adds the tenant header and, when signed in, the login
  /// token. Returns the decoded JSON body.
  Future<dynamic> get(String path, {Map<String, String>? query});

  /// Authenticated POST of a JSON body to an API path. Returns the decoded
  /// JSON body.
  Future<dynamic> post(String path, Map<String, dynamic> body);

  /// Whether a customer is signed in.
  Future<bool> isLoggedIn();

  /// Send the customer to the app's login flow, returning to [returnTo]
  /// afterwards.
  void openLogin(BuildContext context, {required String returnTo});

  /// Take the customer through address, payment and order placement for
  /// [cart]. Returns true when an order was placed.
  Future<bool> checkout(BuildContext context, FoodCart cart);

  /// The brand, e.g. "Udupi Tiffin House" (the tenant's app name).
  String get brandName;

  /// Route where the customer changes their pincode / outlet. A food tenant
  /// is one brand with several outlets, and the outlet comes from the
  /// host's location flow, exactly as for retail stores.
  String get changeOutletPath;

  /// Route of the host's order history (bottom navigation "Orders").
  String get ordersPath;

  /// Route of the host's account screen (bottom navigation "Account").
  String get accountPath;

  /// Route of the host's retail home, for the Grocery side of the switcher.
  String get retailHomePath;

  /// Show the Grocery | Food switcher (hybrid tenants).
  bool get showVerticalSwitcher;

  /// Labels for the switcher, from the tenant's project config.
  String get retailLabel;
  String get foodLabel;

  /// Use built-in sample data instead of the `/food/*` API.
  bool get useMockData;
}

/// Store code of the outlet the customer is ordering from, or null before
/// one is chosen. The host overrides this with its selected-outlet state, so
/// the food menu follows the customer's pincode/outlet choice.
final currentFoodStoreCodeProvider = Provider<String?>((ref) {
  throw UnimplementedError(
    'currentFoodStoreCodeProvider must be overridden by the host app (see lib/di/food_host.dart)',
  );
});

/// Supplied by the host app through a ProviderScope override.
final foodHostProvider = Provider<FoodHost>((ref) {
  throw UnimplementedError(
    'foodHostProvider must be overridden by the host app (see lib/di/food_host.dart)',
  );
});
