import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/product.dart';
import 'product_list_provider.dart' show productRepositoryProvider;

// No autoDispose: once a product has been fetched by id, the result is
// kept for the app's lifetime — revisiting the same product's details
// screen reuses it instead of hitting the network again. Since products
// are read-only in this app, there's nothing that would make a cached
// entry go stale during a session.
final productDetailsProvider = FutureProvider.family<Product, int>((ref, productId) {
  return ref.watch(productRepositoryProvider).fetchById(productId);
});
