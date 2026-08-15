import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/product.dart';
import 'product_list_provider.dart' show productRepositoryProvider;

// autoDispose: once the details screen is popped and nothing is
// watching this anymore, the fetched product is discarded — revisiting
// a product later re-fetches fresh data instead of caching it forever.
final productDetailsProvider = FutureProvider.autoDispose.family<Product, int>((ref, productId) {
  return ref.watch(productRepositoryProvider).fetchById(productId);
});
