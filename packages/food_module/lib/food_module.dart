/// Food vertical for the Universal super-app.
///
/// The host app:
///   1. implements [FoodHost] and overrides [foodHostProvider];
///   2. adds [foodRoutes] to its GoRouter;
///   3. links to [FoodRoutePaths.home], e.g. from a [VerticalSwitcher].
library;

export 'src/domain/entities.dart';
export 'src/domain/food_cart.dart';
export 'src/domain/food_repository.dart';
export 'src/host/food_host.dart';
export 'src/presentation/providers.dart' show foodCartProvider, foodRepositoryProvider;
export 'src/presentation/routes.dart';
export 'src/presentation/widgets/common.dart' show VerticalSwitcher, formatRupees;
export 'src/presentation/widgets/food_bottom_nav.dart';
