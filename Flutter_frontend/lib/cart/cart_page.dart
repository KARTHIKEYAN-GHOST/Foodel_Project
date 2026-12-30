import 'package:flutter/material.dart';
import 'package:flutter_project/dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'cart_item.dart';
import 'cart_provider.dart';

class CartPage extends ConsumerWidget {
  final ApiClient apiClient;

  const CartPage({
    super.key,
    required this.apiClient
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final controller = ref.read(cartProvider.notifier);
    final groupedItems = <String, List<CartItem>>{};

    for (final item in cart.items) {
      groupedItems.putIfAbsent(item.restaurantName, () => []).add(item);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Cart',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          if (cart.isLoaded && cart.items.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_forever),
              onPressed: () => controller.clearCart(),
            ),
        ],
      ),
      body: !cart.isLoaded
          ? Center(
              child: cart.error != null
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Unable to load your cart.'),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => controller.loadCart(),
                          child: const Text('Retry'),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(),
            )
          : cart.items.isEmpty
              ? const Center(child: Text('Your cart is empty.'))
              : ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    for (final entry in groupedItems.entries)
                      Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(entry.key,
                                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                              const Divider(),
                              for (final item in entry.value)
                                _CartItemTile(
                                  item: item,
                                  controller: controller,
                                ),
                              const Divider(),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Subtotal: ${entry.value.fold<double>(0, (sum, item) => sum + item.amount).toString()}',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                      textAlign: TextAlign.center),
                                    ElevatedButton(
                                      onPressed: () {
                                        final items = entry.value.map((item) {
                                          return {
                                            'restaurant_name': item.restaurantName,
                                            'item_name': item.itemName,
                                            'quantity': item.quantity,
                                          };
                                        }).toList();
                                        double itemPrice = entry.value.fold<double>(0, (sum, item) => sum + item.amount);
                                        Map<String, dynamic> data = {
                                          "items": items,
                                          "itemPrice": itemPrice
                                        };
                                        context.push("/paymentPage", extra: data);
                                      },
                                      child: const Text("Buy now"),
                                    )
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Grand Total',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text(cart.totalAmount.toString(),
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _CartItemTile extends StatelessWidget {
  final CartItem item;
  final CartController controller;

  const _CartItemTile({
    required this.item,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.itemName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text('₹${item.itemPrice.toStringAsFixed(2)} each'),
                Text(
                  'Amount: ₹${item.amount.toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove),
            onPressed: () => controller.reduceItem(
              restaurantName: item.restaurantName,
              itemName: item.itemName,
            ),
          ),
          Text(
            '${item.quantity}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => controller.addItem(
              restaurantName: item.restaurantName,
              itemName: item.itemName,
              itemPrice: item.itemPrice,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => controller.removeItem(
              restaurantName: item.restaurantName,
              itemName: item.itemName,
            ),
          ),
        ],
      ),
    );
  }
}