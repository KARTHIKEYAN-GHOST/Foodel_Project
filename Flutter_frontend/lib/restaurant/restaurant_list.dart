import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../dio/dio.dart';
import '../cart/cart_provider.dart';
import 'restaurant_provider.dart';

class RestaurantListPage extends ConsumerWidget {
  final ApiClient apiClient;

  const RestaurantListPage({
    super.key,
    required this.apiClient,        
  });

  Future<void> logout(BuildContext context, WidgetRef ref) async {
  try {
    await apiClient.logout();
    await ref.read(cartProvider.notifier).resetForLogout();
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Logout could not be completed.'),
        ),
      );
    }
    return;
  }

  if (!context.mounted) {
    return;
  }

  context.go('/loginPage');
}

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurantState = ref.watch(restaurantProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Restaurant'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              logout(context, ref);
            },
          ),
          IconButton(
            icon: const Icon(Icons.shopping_cart),
            onPressed: () {
              context.push('/cartPage');
            },
          ),
        ],
      ),
      body: restaurantState.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 12),
                const Text('Unable to load restaurants.'),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () {
                    ref
                        .read(restaurantProvider.notifier)
                        .refreshRestaurants();
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (restaurants) {
          if (restaurants.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => ref
                  .read(restaurantProvider.notifier)
                  .refreshRestaurants(),
              child: ListView(
                children: const [
                  SizedBox(height: 250),
                  Center(child: Text('No restaurant found')),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => ref
                .read(restaurantProvider.notifier)
                .refreshRestaurants(),
            child: ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: restaurants.length,
              itemBuilder: (context, index) {
                final restaurant = restaurants[index];
                final restaurantName = restaurant['name'].toString();
                final rawDistance = restaurant['distance_km'];
                final distanceKm = rawDistance is num
                  ? rawDistance.toDouble()
                  : double.tryParse(rawDistance?.toString() ?? '');
                final distanceText = distanceKm == null
                  ? 'Distance unavailable'
                  : distanceKm < 1
                      ? '${(distanceKm * 1000).round()} m'
                      : '${distanceKm.toStringAsFixed(2)} km';
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text(restaurantName,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          children: [
                            const SizedBox(width: 5),
                            Text(distanceText),
                          ],
                        ),
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios,
                        size: 18,
                      ),
                      onTap: () {
                        context.push("/restaurantMenu", extra: restaurantName);
                      },
                    ),
                  );
              },
            ),
          );
        },
      ),
    );
  }
}