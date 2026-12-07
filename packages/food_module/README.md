# food_module

The food vertical of the Universal super-app: restaurant list, menu, add-on
choices and a one-restaurant food cart.

The package never imports the host app. Everything it needs from the app
(API calls with the tenant header and login token, login, checkout) goes
through the `FoodHost` interface, which the app implements in
`lib/di/food_host.dart` and supplies by overriding `foodHostProvider`.

    host app ──depends on──▶ food_module
    food_module ──knows only──▶ FoodHost

Screens take colours and fonts from `Theme.of(context)`, so they follow each
tenant's branding from the admin panel automatically.

Data comes from `RemoteFoodRepository` (the `/food/*` API) or, while those
endpoints are being built, from `MockFoodRepository`. `FoodHost.useMockData`
chooses.
