import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'product_list_provider.dart' show productRepositoryProvider;

final categoriesProvider = FutureProvider<List<String>>((ref) {
  return ref.watch(productRepositoryProvider).fetchCategories();
});
