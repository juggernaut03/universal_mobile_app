// lib/di/food_host.dart
//
// Composition root for the food vertical: implements the food module's
// FoodHost with services this app already has, so the module shares the
// app's API client (X-Project-Code header, login token, 401 handling),
// session and login screen instead of carrying its own copies.
//
// Supplied to the module in main.dart via
// `foodHostProvider.overrideWith(...)`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_module/food_module.dart';
import 'package:go_router/go_router.dart';

import '../core/branding/app_branding.dart';
import '../core/config/food_feature.dart';
import '../core/constants/app_constants.dart';
import '../presentation/providers/outlet_provider.dart';
import 'infrastructure_providers.dart';

/// The outlet the food menu is for: the same selected outlet the retail side
/// uses, so pincode -> outlet works identically for both. Added to the root
/// ProviderScope in main.dart.
final foodOutletOverride = currentFoodStoreCodeProvider.overrideWith(
  (ref) => ref.watch(selectedOutletProvider).valueOrNull?.storeCode,
);

class AppFoodHost implements FoodHost {
  AppFoodHost(this._ref);

  final Ref _ref;

  String _url(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('${ApiConstants.baseUrl}$path');
    return (query == null || query.isEmpty) ? uri.toString() : uri.replace(queryParameters: query).toString();
  }

  @override
  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _ref.read(apiClientProvider).get(_url(path, query));

  @override
  Future<dynamic> post(String path, Map<String, dynamic> body) =>
      _ref.read(apiClientProvider).postWithAuth(_url(path), body: body);

  @override
  Future<bool> isLoggedIn() => _ref.read(centralizedAuthManagerProvider).isLoggedIn();

  @override
  void openLogin(BuildContext context, {required String returnTo}) {
    context.push('/auth/login?redirectRoute=${Uri.encodeComponent(returnTo)}');
  }

  @override
  Future<bool> checkout(BuildContext context, FoodCart cart) async {
    // Food orders need the backend's /food/orders endpoint (next backend
    // step). Until then, say so plainly instead of pretending to order.
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Food ordering is coming soon'),
        content: Text(
          'You can browse menus and build your cart. Placing the order for '
          '${formatRupees(cart.total)} will be available shortly.',
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('OK')),
        ],
      ),
    );
    return false;
  }

  @override
  String get retailHomePath => '/home';

  @override
  String get ordersPath => '/my-orders';

  @override
  String get accountPath => '/account';

  @override
  String get brandName => AppBranding.instance.appName;

  /// The app's existing pincode/outlet change screen.
  @override
  String get changeOutletPath => '/location-change';

  @override
  bool get showVerticalSwitcher => FoodFeature.isHybrid;

  @override
  String get retailLabel => AppBranding.instance.verticalRetailLabel;

  @override
  String get foodLabel => AppBranding.instance.verticalFoodLabel;

  @override
  bool get useMockData => FoodFeature.useMockData;
}
