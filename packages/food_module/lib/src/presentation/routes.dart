import 'package:go_router/go_router.dart';

import 'screens/food_cart_screen.dart';
import 'screens/food_home_screen.dart';

/// Paths of the food screens inside the host app's router.
abstract final class FoodRoutePaths {
  static const home = '/food';
  static const cart = '/food/cart';
}

/// The food module's routes. The host adds these to its GoRouter.
List<RouteBase> foodRoutes() => [
      GoRoute(
        path: FoodRoutePaths.home,
        builder: (context, state) => const FoodHomeScreen(),
        routes: [
          GoRoute(
            path: 'cart',
            builder: (context, state) => const FoodCartScreen(),
          ),
        ],
      ),
    ];
