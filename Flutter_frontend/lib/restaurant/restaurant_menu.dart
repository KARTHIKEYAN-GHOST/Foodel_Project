import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../dio/dio.dart';
import '../cart/cart_provider.dart';

class RestaurantMenuPage extends ConsumerStatefulWidget {
  final ApiClient apiClient;
  final String restaurant;

  const RestaurantMenuPage({
    super.key,
    required this.apiClient,
    required this.restaurant,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return RestaurantMenuState();
  }
}

class RestaurantMenuState extends ConsumerState<RestaurantMenuPage> {
  bool isLoading = true;
  List<dynamic> items = [];

  @override
  void initState() {
    super.initState();
    getRestaurantItems();
  }

  Future<void> getRestaurantItems() async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final response = await widget.apiClient.getRestaurantItems(widget.restaurant);
      final responseData = response.data;
      final data = responseData is Map ? responseData['message'] : null;

      if (!mounted) {
        return;
      }

      if (data is Map && data['success'] == true && data['menu'] is List) {
        setState(() {
          items = List<dynamic>.from(data['menu']);
        });
      } else {
        setState(() {
          items = [];
        });
        showMessage('Cannot load menu items.');
      }
    } catch (e) {
      if (!mounted) {
        return;
      }
      showMessage('Unable to load menu items.');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });

      }
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> addItem(String itemName, double itemPrice) async {
    try {
      await ref.read(cartProvider.notifier).addItem(
            restaurantName: widget.restaurant,
            itemName: itemName,
            itemPrice: itemPrice,
          );

      if (mounted) {
        showMessage('$itemName added to cart.');
      }
    } catch (e) {
      if (mounted) showMessage('Unable to save the cart.');
    }
  }

  Future<void> logout() async {
  try {
    await widget.apiClient.logout();
    await ref.read(cartProvider.notifier).resetForLogout();
  } catch (e) {
    if (mounted) {
      showMessage('Unable to complete logout.');
    }
    return;
  }

  if (!mounted) {
    return;
  }

  context.go('/loginPage');
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.restaurant,
          style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: logout,
          ),
          IconButton(
            icon: Icon(Icons.shopping_cart),
            onPressed: () {
              context.push('/cartPage');
            },
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
              ? RefreshIndicator(
                  onRefresh: getRestaurantItems,
                  child: ListView(
                    children: const [
                      SizedBox(height: 250),
                      Center(
                        child: Text('No food items found in this restaurant.'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: getRestaurantItems,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(10),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      if (item is! Map) {
                        return const SizedBox.shrink();
                      }
                      final itemName = item['item_name']?.toString() ?? '';
                      final rawPrice = item['item_price'];
                      final itemPrice = rawPrice is num
                          ? rawPrice.toDouble()
                          : double.tryParse(rawPrice?.toString() ?? '') ?? 0.0;
                      final itemImage = item['item_image']?.toString() ?? '';
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(10),
                          leading: SizedBox(
                            width: 70,
                            height: 70,
                            child: itemImage.isEmpty
                                ? const Icon(Icons.fastfood, size: 35)
                                : Image.network(
                                    '${ApiClient.baseUrl}$itemImage',
                                    fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image)
                                  ),
                          ),
                          title: Text(itemName,
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(itemPrice.toString()),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.add_shopping_cart),
                                onPressed: () => addItem(itemName, itemPrice)
                              ),
                              ElevatedButton(
                                onPressed:  () {
                                  Map<String, dynamic> data = {
                                    "items": [
                                      {
                                        "restaurant_name": widget.restaurant,
                                        "item_name": itemName,
                                        "quantity": 1
                                      }
                                    ],
                                    "itemPrice": itemPrice
                                  };
                                  context.push('/paymentPage', extra: data);
                                },
                                child: const Text('Buy now'),
                              )
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}