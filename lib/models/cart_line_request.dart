/// The `{id, quantity}` shape the carts API expects in request bodies —
/// distinct from `CartItem`, which is what it sends back in responses.
class CartLineRequest {
  const CartLineRequest({required this.productId, required this.quantity});

  final int productId;
  final int quantity;

  Map<String, dynamic> toJson() => {'id': productId, 'quantity': quantity};
}
