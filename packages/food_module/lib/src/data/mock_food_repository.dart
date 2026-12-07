import '../domain/entities.dart';
import '../domain/food_repository.dart';
import 'food_json.dart';

/// Built-in sample catalog for demos and tests (FOOD_USE_MOCK). It mirrors
/// the backend's demo seed (Universal_Ecommerce_API
/// scripts/seed_food_demo.js): one brand, Udupi Tiffin House, with outlets
/// UTH01–UTH04, one menu, and per-outlet prices and availability. Responses
/// (The lunch-only window on Udupi Meals is not simulated.) Responses
/// are built in the API's JSON shape and go through the same parser as real
/// ones.
class MockFoodRepository implements FoodRepository {
  MockFoodRepository({this.latency = const Duration(milliseconds: 350)});

  final Duration latency;

  /// Store codes of the sample outlets.
  static List<String> get outletCodes => [for (final o in _outlets) o['store_code'] as String];

  @override
  Future<RestaurantMenu> getMenu(String storeCode) async {
    await Future<void>.delayed(latency);
    final outlet = _outlets.where((o) => o['store_code'] == storeCode).firstOrNull;
    if (outlet == null) throw StateError('Outlet not found: $storeCode');
    return restaurantMenuFromJson(_menuJson(outlet));
  }
}

const _brand = 'Udupi Tiffin House';

const _outlets = <Map<String, dynamic>>[
  {
    'store_code': 'UTH01',
    'area': 'Shivaji Nagar',
    'store_address': 'JM Road, Shivaji Nagar, Pune 411005',
    'prep_time_min': 20,
    'rating_avg': 4.4,
    'rating_count': 1240,
    'min_order_amount': 99,
    'package_fee': 10,
  },
  {
    'store_code': 'UTH02',
    'area': 'FC Road',
    'store_address': 'Fergusson College Road, Pune 411004',
    'prep_time_min': 25,
    'rating_avg': 4.3,
    'rating_count': 860,
    'min_order_amount': 99,
    'package_fee': 10,
  },
  {
    'store_code': 'UTH03',
    'area': 'Camp',
    'store_address': 'MG Road, Camp, Pune 411001',
    'prep_time_min': 25,
    'rating_avg': 4.1,
    'rating_count': 410,
    'min_order_amount': 149,
    'package_fee': 10,
  },
  {
    'store_code': 'UTH04',
    'area': 'Baner',
    'store_address': 'Baner Road, Baner, Pune 411045',
    'prep_time_min': 30,
    'rating_avg': 4.5,
    'rating_count': 590,
    'min_order_amount': 99,
    'package_fee': 15,
  },
];

const _priceDelta = {'UTH01': 0, 'UTH02': 0, 'UTH03': 5, 'UTH04': 10};

Map<String, dynamic> _opt(String id, String name, [num price = 0]) => {
  '_id': id,
  'name': name,
  'price': price,
  'food_type': 'veg',
  'is_available': true,
};

const _media = 'https://pagariyamart.com/media/food-demo';

final _addonGroups = <Map<String, dynamic>>[
  {
    'group_id': 'AG0001',
    'name': 'Extra chutney & sambar',
    'min_select': 0,
    'max_select': 3,
    'options': [
      _opt('AG0001-1', 'Coconut chutney', 10),
      _opt('AG0001-2', 'Sambar bowl', 20),
      _opt('AG0001-3', 'Chutney pudi with ghee', 25),
    ],
  },
  {
    'group_id': 'AG0002',
    'name': 'Make it special',
    'min_select': 0,
    'max_select': 2,
    'options': [
      _opt('AG0002-1', 'Extra ghee', 20),
      _opt('AG0002-2', 'Extra benne (white butter)', 25),
      _opt('AG0002-3', 'Podi sprinkle', 15),
    ],
  },
  {
    'group_id': 'AG0003',
    'name': 'Cup size',
    'min_select': 1,
    'max_select': 1,
    'options': [_opt('AG0003-1', 'Regular'), _opt('AG0003-2', 'Large', 20)],
  },
  {
    'group_id': 'AG0004',
    'name': 'Sugar',
    'min_select': 1,
    'max_select': 1,
    'options': [_opt('AG0004-1', 'Regular sugar'), _opt('AG0004-2', 'Less sugar'), _opt('AG0004-3', 'No sugar')],
  },
  {
    'group_id': 'AG0005',
    'name': 'Add to your meal',
    'min_select': 0,
    'max_select': 3,
    'options': [
      _opt('AG0005-1', 'Extra chapati (2)', 30),
      _opt('AG0005-2', 'Extra sweet', 40),
      _opt('AG0005-3', 'Extra curd', 20),
    ],
  },
];

const _categories = [
  ('MC0001', 'Idli & Vada', 'Steamed and fried, made fresh through the morning', 'MI0004'),
  ('MC0002', 'Tiffin Specials', 'Udupi and Bengaluru breakfast classics', 'MI0009'),
  ('MC0003', 'Dosa & Uttapam', 'Off the tawa, crisp and golden', 'MI0013'),
  ('MC0004', 'Meals & Rice Bath', 'Banana-leaf lunch and Karnataka rice dishes', 'MI0022'),
  ('MC0005', 'Coffee & Drinks', 'Filter coffee, chai and coolers', 'MI0028'),
  ('MC0006', 'Sweets', 'Ghee sweets and payasam', 'MI0032'),
];

typedef _Item =
    ({
      String code,
      String name,
      String category,
      num price,
      String description,
      bool bestseller,
      List<String> addons,
      num? mrp,
      List<String>? only,
      List<String> soldOutAt,
      List<String> tags,
    });

_Item _item(
  String code,
  String name,
  String category,
  num price, {
  String description = '',
  bool bestseller = false,
  List<String> addons = const [],
  num? mrp,
  List<String>? only,
  List<String> soldOutAt = const [],
  List<String> tags = const [],
}) => (
  code: code,
  name: name,
  category: category,
  price: price,
  description: description,
  bestseller: bestseller,
  addons: addons,
  mrp: mrp,
  only: only,
  soldOutAt: soldOutAt,
  tags: tags,
);

final _items = <_Item>[
  _item(
    'MI0001',
    'Idli Sambar (2 pcs)',
    'MC0001',
    60,
    description: 'Soft steamed rice and urad dal idlis with hot sambar and coconut chutney.',
    bestseller: true,
    addons: ['AG0001'],
  ),
  _item(
    'MI0002',
    'Rava Idli (2 pcs)',
    'MC0001',
    70,
    description: 'Bengaluru-style semolina idli with cashew, carrot and coriander, served with sagu and chutney.',
    addons: ['AG0001'],
  ),
  _item(
    'MI0003',
    'Medu Vada (2 pcs)',
    'MC0001',
    70,
    description: 'Crisp, fluffy urad dal vadas with pepper and curry leaves, with sambar and chutney.',
    addons: ['AG0001'],
  ),
  _item(
    'MI0004',
    'Idli Vada',
    'MC0001',
    80,
    description: 'One idli and one medu vada with sambar and coconut chutney. The classic order.',
    bestseller: true,
    addons: ['AG0001'],
  ),
  _item(
    'MI0005',
    'Mosaru Vade (Dahi Vada)',
    'MC0001',
    90,
    description: 'Medu vada soaked in lightly spiced curd, finished with chilli powder and coriander.',
  ),
  _item(
    'MI0006',
    'Ven Pongal',
    'MC0002',
    90,
    description: 'Rice and moong dal cooked soft with ghee, black pepper, cumin and cashew.',
    addons: ['AG0001', 'AG0002'],
  ),
  _item(
    'MI0007',
    'Khara Bath (Upma)',
    'MC0002',
    65,
    description: 'Semolina cooked with vegetables, ginger, green chilli and curry leaves.',
    soldOutAt: ['UTH02'],
  ),
  _item('MI0008', 'Kesari Bath', 'MC0002', 65, description: 'Semolina sweet with ghee, saffron, cashew and raisins.'),
  _item(
    'MI0009',
    'Chow Chow Bath',
    'MC0002',
    110,
    description: 'Khara bath and kesari bath on one plate, the Bengaluru breakfast pair.',
    bestseller: true,
  ),
  _item(
    'MI0010',
    'Poori Sagu',
    'MC0002',
    90,
    description: 'Three puffed pooris with potato sagu and chutney.',
    only: ['UTH01', 'UTH04'],
  ),
  _item(
    'MI0011',
    'Mangalore Buns (2 pcs)',
    'MC0002',
    80,
    description: 'Fluffy, mildly sweet banana pooris from coastal Karnataka, with coconut chutney.',
    only: ['UTH01', 'UTH02', 'UTH04'],
  ),
  _item(
    'MI0012',
    'Goli Baje (6 pcs)',
    'MC0002',
    80,
    description: 'Mangalore bajji: soft fritters of maida and curd with coconut chutney.',
  ),
  _item(
    'MI0013',
    'Masala Dosa',
    'MC0003',
    100,
    description: 'Golden, crisp dosa with potato palya, sambar and coconut chutney.',
    bestseller: true,
    addons: ['AG0001', 'AG0002'],
  ),
  _item(
    'MI0014',
    'Plain Dosa',
    'MC0003',
    80,
    description: 'Crisp rice and urad dal dosa with sambar and chutney.',
    addons: ['AG0001', 'AG0002'],
  ),
  _item(
    'MI0015',
    'Set Dosa (3 pcs)',
    'MC0003',
    95,
    description: 'Three soft, spongy dosas with vegetable sagu and chutney.',
    addons: ['AG0001'],
  ),
  _item(
    'MI0016',
    'Benne Masala Dosa',
    'MC0003',
    130,
    description: 'Davangere-style dosa roasted in white butter, with potato palya and chutney.',
    bestseller: true,
    addons: ['AG0001', 'AG0002'],
    mrp: 150,
  ),
  _item(
    'MI0017',
    'Mysore Masala Dosa',
    'MC0003',
    120,
    description: 'Spread with spicy red chutney and filled with potato palya.',
    addons: ['AG0001', 'AG0002'],
    tags: ['Spicy'],
  ),
  _item(
    'MI0018',
    'Rava Masala Dosa',
    'MC0003',
    120,
    description: 'Lacy, crisp semolina dosa with cumin, pepper and coriander, filled with potato palya.',
    addons: ['AG0001'],
  ),
  _item(
    'MI0019',
    'Neer Dosa (3 pcs)',
    'MC0003',
    90,
    description: 'Thin, soft rice crepes from Tulu Nadu, with coconut chutney.',
  ),
  _item(
    'MI0020',
    'Paper Masala Dosa',
    'MC0003',
    150,
    description: 'Extra-long, paper-thin crisp dosa with potato palya on the side.',
    addons: ['AG0001'],
    only: ['UTH01', 'UTH02', 'UTH04'],
  ),
  _item(
    'MI0021',
    'Onion Uttapam',
    'MC0003',
    110,
    description: 'Thick rice pancake topped with onion, green chilli and coriander.',
    addons: ['AG0001', 'AG0002'],
  ),
  _item(
    'MI0022',
    'Udupi Meals',
    'MC0004',
    190,
    description:
        'Lunch only (12 to 3:30 pm). Rice, chapati, sambar, rasam, palya, kootu, curd, pickle, papad and a sweet, served on banana leaf.',
    bestseller: true,
    addons: ['AG0005'],
  ),
  _item(
    'MI0023',
    'Bisi Bele Bath',
    'MC0004',
    120,
    description: 'Rice, toor dal and vegetables cooked with bisi bele bath masala, topped with ghee and boondi.',
    addons: ['AG0002'],
  ),
  _item(
    'MI0024',
    'Puliyogare',
    'MC0004',
    100,
    description: 'Tamarind rice with peanuts, curry leaves and roasted spice powder.',
  ),
  _item(
    'MI0025',
    'Chitranna (Lemon Rice)',
    'MC0004',
    90,
    description: 'Rice tempered with lemon, turmeric, peanuts, green chilli and curry leaves.',
  ),
  _item(
    'MI0026',
    'Mosaru Anna (Curd Rice)',
    'MC0004',
    90,
    description: 'Curd rice tempered with mustard, ginger and curry leaves, with pickle.',
  ),
  _item(
    'MI0027',
    'Vangi Bath',
    'MC0004',
    110,
    description: 'Brinjal rice with vangi bath masala and a cup of raita.',
    soldOutAt: ['UTH03'],
  ),
  _item(
    'MI0028',
    'Filter Coffee',
    'MC0005',
    40,
    description: 'Strong decoction with frothy hot milk, served in a davara and tumbler.',
    bestseller: true,
    addons: ['AG0003', 'AG0004'],
  ),
  _item(
    'MI0029',
    'Masala Chai',
    'MC0005',
    35,
    description: 'Tea brewed with ginger, cardamom and milk.',
    addons: ['AG0003', 'AG0004'],
  ),
  _item(
    'MI0030',
    'Badam Milk',
    'MC0005',
    70,
    description: 'Hot or chilled milk with ground almond, saffron and cardamom.',
  ),
  _item(
    'MI0031',
    'Majjige (Spiced Buttermilk)',
    'MC0005',
    45,
    description: 'Thin buttermilk with ginger, green chilli, curry leaves and coriander.',
  ),
  _item('MI0032', 'Mysore Pak (2 pcs)', 'MC0006', 80, description: 'Ghee-rich gram flour sweet from Mysuru.'),
  _item('MI0033', 'Gulab Jamun (2 pcs)', 'MC0006', 70, description: 'Soft khoya dumplings in cardamom sugar syrup.'),
  _item(
    'MI0034',
    'Semiya Payasam',
    'MC0006',
    80,
    description: 'Vermicelli cooked in milk with ghee, cardamom, cashew and raisins.',
    only: ['UTH01', 'UTH03'],
  ),
  _item(
    'MI0035',
    'Holige (Obbattu)',
    'MC0006',
    90,
    description: 'Sweet flatbread stuffed with chana dal and jaggery, served with ghee.',
  ),
];

/// The same shape as GET /api/food/stores/{storeCode}/menu.
Map<String, dynamic> _menuJson(Map<String, dynamic> outlet) {
  final code = outlet['store_code'] as String;
  final delta = _priceDelta[code] ?? 0;
  final sold = _items.where((i) => i.only == null || i.only!.contains(code)).toList();
  final usedGroups = {for (final i in sold) ...i.addons};

  return {
    'restaurant': {
      'store_code': code,
      'mobile_outlet_name': '$_brand - ${outlet['area']}',
      'brand_name': _brand,
      'store_address': outlet['store_address'],
      'cover_url': '$_media/cover.jpg',
      'cuisine_names': ['South Indian', 'Udupi', 'Beverages'],
      'cost_for_two': 250,
      'prep_time_min': outlet['prep_time_min'],
      'veg_only': true,
      'is_open': true,
      'rating_avg': outlet['rating_avg'],
      'rating_count': outlet['rating_count'],
      'min_order_amount': outlet['min_order_amount'],
      'package_fee': outlet['package_fee'],
      'gst_pct': 5,
    },
    'categories': [
      for (final (id, name, description, cover) in _categories)
        {
          'menu_category_id': id,
          'name': name,
          'description': description,
          'image_link': '$_media/items/$cover.jpg',
          'items': [
            for (final i in sold.where((i) => i.category == id))
              {
                'item_code': i.code,
                'name': i.name,
                'description': i.description,
                'image': '$_media/items/${i.code}.jpg',
                'tags': i.tags,
                'menu_category_id': id,
                'food_type': 'veg',
                'is_bestseller': i.bestseller,
                'addon_group_ids': i.addons,
                'store_code': code,
                'price': i.price + delta,
                'mrp': i.mrp == null ? null : i.mrp! + delta,
                'is_available': !i.soldOutAt.contains(code),
              },
          ],
        },
    ],
    'addon_groups': [
      for (final g in _addonGroups)
        if (usedGroups.contains(g['group_id'])) g,
    ],
  };
}
