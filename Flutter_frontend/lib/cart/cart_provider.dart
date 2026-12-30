import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../restaurant/restaurant_provider.dart';
import 'cart_item.dart';

final cartProvider = NotifierProvider<CartController, CartState>(CartController.new);

class CartState {
  final List<CartItem> items;
  final bool isLoaded;
  final String? error;

  const CartState({
    this.items = const [],
    this.isLoaded = false,
    this.error,
  });

  double get totalAmount => items.fold(0.0, (total, item) => total + item.amount);
  int get totalQuantity => items.fold(0, (total, item) => total + item.quantity);

  CartState copyWith({
    List<CartItem>? items,
    bool? isLoaded,
    String? error,
    bool clearError = false,
  }) {
    return CartState(
      items: items ?? this.items,
      isLoaded: isLoaded ?? this.isLoaded,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class CartController extends Notifier<CartState> {
  String? _currentUser;
  int _userGeneration = 0;
  Future<void> _writeQueue = Future<void>.value();

  @override
  CartState build() {
    Future.microtask(() {
      if (!state.isLoaded && state.error == null) {
        loadCart();
      }
    });

    return const CartState();
  }

  Future<String> _getStorageKey(String user) async {
    return 'foodel_cart_${Uri.encodeComponent(user)}';
  }

  Future<String> _fetchCurrentUser() async {
    final apiClient = ref.read(apiClientProvider);
    final response = await apiClient.getUser();
    final responseData = response.data;
    final user = responseData is Map ? responseData['message'] : null;

    if (user is! String || user.trim().isEmpty || user == 'Guest') {
      throw Exception('Unable to identify the user.');
    }

    return user.trim();
  }

  Future<void> loadCart() async {
    final generation = _userGeneration;

    try {
      final user = await _fetchCurrentUser();

      if (generation != _userGeneration) return;

      if (_currentUser != user) {
        _currentUser = user;
        state = const CartState();
      }

      final key = await _getStorageKey(user);
      final preferences = await SharedPreferences.getInstance();

      if (generation != _userGeneration) return;

      final savedCart = preferences.getString(key);
      final items = <CartItem>[];

      if (savedCart != null) {
        final decoded = jsonDecode(savedCart);

        if (decoded is List) {
          for (final entry in decoded) {
            if (entry is Map) {
              items.add(
                CartItem.fromJson(
                  Map<String, dynamic>.from(entry),
                ),
              );
            }
          }
        }
      }

      if (generation != _userGeneration) return;

      state = CartState(
        items: List<CartItem>.unmodifiable(items),
        isLoaded: true,
      );
    } catch (e) {
      if (generation != _userGeneration) return;

      state = const CartState(
        isLoaded: false,
        error: 'Unable to load your cart.',
      );
    }
  }

  Future<void> switchUser() async {
    _userGeneration++;
    _currentUser = null;
    state = const CartState();
    await loadCart();
  }

  Future<void> resetForLogout() async {
    _userGeneration++;
    _currentUser = null;
    state = const CartState();
  }

  Future<void> _ensureLoaded() async {
    if (!state.isLoaded) {
      await loadCart();
    }

    if (!state.isLoaded || _currentUser == null) {
      throw StateError(
        state.error ?? 'Cart cannot be loaded.',
      );
    }

    final authenticatedUser = await _fetchCurrentUser();

    if (authenticatedUser != _currentUser) {
      await switchUser();
    }

    if (!state.isLoaded) {
      throw StateError('Unable to load the current user cart.');
    }
  }

  Future<void> _persistCart() async {
    final user = _currentUser;

    if (user == null) {
      throw StateError('No user for cart storage.');
    }

    final key = await _getStorageKey(user);

    final encoded = jsonEncode(
      state.items.map((item) => item.toJson()).toList(),
    );

    final operation = _writeQueue.then((_) async {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(key, encoded);
    });

    _writeQueue = operation.catchError((Object _) {});
    await operation;
  }

  Future<void> addItem({
    required String restaurantName,
    required String itemName,
    required double itemPrice,
  }) async {
    await _ensureLoaded();

    final updatedItems = List<CartItem>.from(state.items);

    final index = updatedItems.indexWhere(
      (item) =>
          item.restaurantName == restaurantName &&
          item.itemName == itemName,
    );

    if (index >= 0) {
      updatedItems[index] = updatedItems[index].copyWith(
        quantity: updatedItems[index].quantity + 1,
      );
    } else {
      updatedItems.add(
        CartItem(
          restaurantName: restaurantName,
          itemName: itemName,
          itemPrice: itemPrice,
          quantity: 1,
        ),
      );
    }

    state = state.copyWith(
      items: List<CartItem>.unmodifiable(updatedItems),
      clearError: true,
    );

    await _persistCart();
  }

  Future<void> reduceItem({
    required String restaurantName,
    required String itemName,
  }) async {
    await _ensureLoaded();

    final updatedItems = List<CartItem>.from(state.items);

    final index = updatedItems.indexWhere(
      (item) =>
          item.restaurantName == restaurantName &&
          item.itemName == itemName,
    );

    if (index == -1) return;

    final item = updatedItems[index];

    if (item.quantity <= 1) {
      updatedItems.removeAt(index);
    } else {
      updatedItems[index] = item.copyWith(
        quantity: item.quantity - 1,
      );
    }

    state = state.copyWith(
      items: List<CartItem>.unmodifiable(updatedItems),
      clearError: true,
    );

    await _persistCart();
  }

  Future<void> removeItem({
    required String restaurantName,
    required String itemName,
  }) async {
    await _ensureLoaded();

    final updatedItems = state.items
        .where(
          (item) =>
              item.restaurantName != restaurantName ||
              item.itemName != itemName,
        )
        .toList();

    if (updatedItems.length == state.items.length) return;

    state = state.copyWith(
      items: List<CartItem>.unmodifiable(updatedItems),
      clearError: true,
    );

    await _persistCart();
  }

  Future<void> clearCart() async {
    await _ensureLoaded();

    state = state.copyWith(
      items: const [],
      clearError: true,
    );

    await _persistCart();
  }
}