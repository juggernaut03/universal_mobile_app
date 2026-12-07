import '../domain/entities.dart';
import '../domain/food_repository.dart';
import '../host/food_host.dart';
import 'food_json.dart';

/// Reads the catalog from the backend: GET /api/food/stores/{storeCode}/menu
/// (Universal_Ecommerce_API routes/food.js), `{success, data}` envelope.
class RemoteFoodRepository implements FoodRepository {
  RemoteFoodRepository(this._host);

  final FoodHost _host;

  @override
  Future<RestaurantMenu> getMenu(String storeCode) async {
    final body = await _host.get('/food/stores/${Uri.encodeComponent(storeCode)}/menu');
    final data = body is Map ? body['data'] : null;
    if (data is! Map) {
      final message = body is Map ? body['message'] : null;
      throw StateError(message is String && message.isNotEmpty ? message : 'Menu response had no data');
    }
    return restaurantMenuFromJson(Map<String, dynamic>.from(data));
  }
}
