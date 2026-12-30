class CartItem {
  final String restaurantName;
  final String itemName;
  final double itemPrice;
  final int quantity;

  const CartItem({
    required this.restaurantName,
    required this.itemName,
    required this.itemPrice,
    required this.quantity,
  });

  double get amount => itemPrice * quantity;

  CartItem copyWith({int? quantity}) {
    return CartItem(
      restaurantName: restaurantName,
      itemName: itemName,
      itemPrice: itemPrice,
      quantity: quantity ?? this.quantity,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'restaurant_name': restaurantName,
      'item_name': itemName,
      'item_price': itemPrice,
      'quantity': quantity,
    };
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      restaurantName: json['restaurant_name'] as String,
      itemName: json['item_name'] as String,
      itemPrice: (json['item_price'] as num).toDouble(),
      quantity: (json['quantity'] as num).toInt(),
    );
  }
}