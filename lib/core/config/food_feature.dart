// lib/core/config/food_feature.dart
//
// Gate for the food vertical (packages/food_module). Two switches, both must
// be on:
//
//   1. Compile time: --dart-define=FOOD_ENABLED=true. Off by default, so a
//      retail tenant's build (tool/build_tenant.sh) behaves exactly as before
//      and the compiler drops the unreachable food code paths.
//   2. Run time: the tenant's business_type from GET /api/project-config is
//      'food' or 'hybrid'.
//
// FOOD_BUSINESS_TYPE_OVERRIDE is for local testing only: it stands in for the
// server value so the food side can be tried against a retail dev tenant
// without changing that tenant's config. It is ignored unless FOOD_ENABLED
// is also set.

import '../branding/app_branding.dart';

abstract final class FoodFeature {
  static const bool compiledIn = bool.fromEnvironment('FOOD_ENABLED');

  static const String _businessTypeOverride = String.fromEnvironment('FOOD_BUSINESS_TYPE_OVERRIDE');

  /// Use the module's built-in sample catalog instead of the backend's
  /// GET /api/food/stores/{storeCode}/menu. Off by default; for offline demos.
  static const bool useMockData = bool.fromEnvironment('FOOD_USE_MOCK');

  static String get businessType {
    if (!compiledIn) return 'retail';
    if (_businessTypeOverride.isNotEmpty) return _businessTypeOverride;
    return AppBranding.instance.businessType;
  }

  static bool get isEnabled => businessType == 'food' || businessType == 'hybrid';
  static bool get isHybrid => businessType == 'hybrid';
  static bool get isFoodOnly => businessType == 'food';

  /// Where "home" is for this tenant.
  static String get homePath {
    if (isFoodOnly) return '/food';
    if (isHybrid && AppBranding.instance.defaultVertical == 'food') return '/food';
    return '/home';
  }
}
