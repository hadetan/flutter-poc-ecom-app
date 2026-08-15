class CartItem {
  const CartItem({
    required this.productId,
    required this.title,
    required this.price,
    required this.quantity,
    required this.total,
    required this.discountedTotal,
    required this.thumbnail,
  });

  final int productId;
  final String title;
  final double price;
  final int quantity;
  final double total;
  // DummyJSON is inconsistent here: a plain GET on a cart returns this
  // value under the key `discountedTotal`, but the create/update calls
  // this app actually makes return it as `discountedPrice`. Both are
  // read so parsing doesn't break if that ever changes.
  final double discountedTotal;
  final String thumbnail;

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      productId: json['id'] as int,
      title: json['title'] as String,
      price: (json['price'] as num).toDouble(),
      quantity: json['quantity'] as int,
      total: (json['total'] as num).toDouble(),
      discountedTotal: ((json['discountedPrice'] ?? json['discountedTotal']) as num).toDouble(),
      thumbnail: json['thumbnail'] as String,
    );
  }
}
