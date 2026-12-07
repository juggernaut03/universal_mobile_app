import 'package:flutter_test/flutter_test.dart';
import 'package:food_module/food_module.dart';
import 'package:food_module/src/data/mock_food_repository.dart';

const _restaurantA = Restaurant(storeCode: 'R1', name: 'A', packagingFee: 20, gstPct: 5, minOrderAmount: 200);
const _restaurantB = Restaurant(storeCode: 'R2', name: 'B');

const _bread = AddonGroup(
  id: 'AG1',
  name: 'Bread',
  minSelect: 1,
  maxSelect: 1,
  options: [
    AddonOption(id: 'roti', name: 'Roti'),
    AddonOption(id: 'naan', name: 'Butter Naan', price: 20),
  ],
);

const _curry = MenuItem(
  itemCode: 'MI1',
  name: 'Paneer Butter Masala',
  menuCategoryId: 'MC1',
  foodType: FoodType.veg,
  price: 240,
  addonGroupIds: ['AG1'],
);

const _coffee = MenuItem(itemCode: 'MI2', name: 'Coffee', menuCategoryId: 'MC2', foodType: FoodType.veg, price: 35);

SelectedAddon _pick(String optionId) =>
    SelectedAddon(groupId: 'AG1', groupName: 'Bread', option: _bread.options.firstWhere((o) => o.id == optionId));

void main() {
  group('FoodCart', () {
    test('add-on prices are part of the line price', () {
      final cart = FoodCart.empty.add(from: _restaurantA, item: _curry, groups: [_bread], addons: [_pick('naan')]);
      expect(cart.lines.single.unitPrice, 260);
      expect(cart.itemTotal, 260);
    });

    test('the same dish with the same add-ons merges into one line', () {
      var cart = FoodCart.empty.add(from: _restaurantA, item: _curry, groups: [_bread], addons: [_pick('naan')]);
      cart = cart.add(from: _restaurantA, item: _curry, groups: [_bread], addons: [_pick('naan')]);
      expect(cart.lines, hasLength(1));
      expect(cart.lines.single.quantity, 2);
    });

    test('the same dish with different add-ons is a separate line', () {
      var cart = FoodCart.empty.add(from: _restaurantA, item: _curry, groups: [_bread], addons: [_pick('naan')]);
      cart = cart.add(from: _restaurantA, item: _curry, groups: [_bread], addons: [_pick('roti')]);
      expect(cart.lines, hasLength(2));
      expect(cart.quantityOf('MI1'), 2);
      expect(cart.itemTotal, 500);
    });

    test('a required add-on group must be chosen', () {
      expect(
        () => FoodCart.empty.add(from: _restaurantA, item: _curry, groups: [_bread]),
        throwsA(isA<AddonSelectionException>()),
      );
    });

    test('choosing more than max_select is rejected', () {
      expect(
        () => FoodCart.empty.add(
          from: _restaurantA,
          item: _curry,
          groups: [_bread],
          addons: [_pick('naan'), _pick('roti')],
        ),
        throwsA(isA<AddonSelectionException>()),
      );
    });

    test('a cart holds one restaurant only', () {
      final cart = FoodCart.empty.add(from: _restaurantA, item: _coffee, groups: const []);
      expect(
        () => cart.add(from: _restaurantB, item: _coffee, groups: const []),
        throwsA(isA<DifferentRestaurantException>()),
      );
    });

    test('bill adds packaging and GST on items plus packaging', () {
      final cart = FoodCart.empty.add(from: _restaurantA, item: _curry, groups: [_bread], addons: [_pick('roti')]);
      // 240 items + 20 packaging = 260; 5% GST = 13; total 273.
      expect(cart.packagingFee, 20);
      expect(cart.gst, 13);
      expect(cart.total, 273);
    });

    test('minimum order shortfall', () {
      final cart = FoodCart.empty.add(from: _restaurantA, item: _coffee, groups: const []);
      expect(cart.shortOfMinimum, 165);
    });

    test('removing the last item empties the cart and forgets the restaurant', () {
      final cart = FoodCart.empty.add(from: _restaurantA, item: _coffee, groups: const []).removeOne('MI2');
      expect(cart.isEmpty, isTrue);
      expect(cart.restaurant, isNull);
      // ...so another restaurant can be started without a conflict.
      cart.add(from: _restaurantB, item: _coffee, groups: const []);
    });
  });

  group('MockFoodRepository (one brand, several outlets)', () {
    final repo = MockFoodRepository(latency: Duration.zero);

    test('every outlet has a menu whose add-on groups are all present', () async {
      for (final code in MockFoodRepository.outletCodes) {
        final menu = await repo.getMenu(code);
        expect(menu.restaurant.storeCode, code);
        expect(menu.restaurant.brandName, 'Udupi Tiffin House');
        expect(menu.categories, isNotEmpty, reason: code);
        for (final item in menu.categories.expand((c) => c.items)) {
          expect(menu.groupsFor(item).length, item.addonGroupIds.length, reason: '$code / ${item.name}');
        }
      }
    });

    test('prices, range and stock differ per outlet', () async {
      MenuItem find(RestaurantMenu m, String code) =>
          m.categories.expand((c) => c.items).firstWhere((i) => i.itemCode == code);
      bool sells(RestaurantMenu m, String code) => m.categories.expand((c) => c.items).any((i) => i.itemCode == code);

      final shivajiNagar = await repo.getMenu('UTH01');
      final fcRoad = await repo.getMenu('UTH02');
      final baner = await repo.getMenu('UTH04');

      expect(find(shivajiNagar, 'MI0013').price, 100); // Masala Dosa
      expect(find(baner, 'MI0013').price, 110);
      expect(sells(fcRoad, 'MI0010'), isFalse); // Poori Sagu: Shivaji Nagar and Baner only
      expect(sells(baner, 'MI0010'), isTrue);
      expect(find(fcRoad, 'MI0007').isAvailable, isFalse); // Khara Bath sold out at FC Road
      expect(find(shivajiNagar, 'MI0007').isAvailable, isTrue);
    });

    test('unknown outlet is an error', () {
      expect(repo.getMenu('NOPE'), throwsA(isA<StateError>()));
    });
  });
}
