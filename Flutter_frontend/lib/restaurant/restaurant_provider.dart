import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../dio/dio.dart';
import '../location/user_location.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  throw UnimplementedError('ApiClient must be overridden in ProviderScope.');
});
final restaurantProvider = AsyncNotifierProvider<RestaurantController, List<dynamic>>(RestaurantController.new,);

class RestaurantController extends AsyncNotifier<List<dynamic>> {
  @override
  Future<List<dynamic>> build() async {
    return fetchRestaurants();
  }

  Future<List<dynamic>> fetchRestaurants() async {
    final apiClient = ref.read(apiClientProvider);
    double? latitude;
    double? longitude;

    try {
      final position = await determineLocation();
      latitude = position.latitude;
      longitude = position.longitude;
    } catch (e) {
      return Future.error("Error in fetching location.");
    }

    final response = await apiClient.listRestaurant(latitude, longitude);
    final responseData = response.data;
    final data = responseData is Map ? responseData['message'] : null;

    if (data is Map && data['success'] == true) {
      final restaurants = data['restaurant'];

      if (restaurants is List) {
        return List<dynamic>.from(restaurants);
      }
    }
    throw Exception('Cannot load restaurant list.');
  }

  Future<void> refreshRestaurants() async {
    state = await AsyncValue.guard(fetchRestaurants);
  }
}