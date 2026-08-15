import 'cart_item.dart';

class Cart {
  const Cart({
    required this.id,
    required this.items,
    required this.total,
    required this.discountedTotal,
    required this.totalQuantity,
  });

  final int id;
  final List<CartItem> items;
  final double total;
  final double discountedTotal;
  final int totalQuantity;

  /// The signed-in-but-nothing-added-yet state. Reused by identity (not
  /// just value) so notifier code and tests can compare against it directly.
  static const empty = Cart(id: 0, items: [], total: 0, discountedTotal: 0, totalQuantity: 0);

  bool get isEmpty => items.isEmpty;

  factory Cart.fromJson(Map<String, dynamic> json) {
    return Cart(
      id: json['id'] as int,
      items: (json['products'] as List<dynamic>)
          .map((e) => CartItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: (json['total'] as num).toDouble(),
      discountedTotal: (json['discountedTotal'] as num).toDouble(),
      totalQuantity: json['totalQuantity'] as int,
    );
  }
}
