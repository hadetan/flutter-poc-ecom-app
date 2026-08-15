import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_poc/features/products/data/product_repository.dart';
import 'package:flutter_poc/features/products/providers/product_list_provider.dart';
import 'package:flutter_poc/models/product.dart';
import 'package:flutter_poc/models/product_list_result.dart';

class _Call {
  _Call(this.method, this.args);
  final String method;
  final Map<String, dynamic> args;
}

class _FakeProductRepository implements ProductRepository {
  _FakeProductRepository(this._resultForCall);

  final ProductListResult Function(_Call call) _resultForCall;
  final List<_Call> calls = [];

  @override
  Future<ProductListResult> fetchProducts({
    required int limit,
    required int skip,
    required String sortBy,
    required String order,
  }) async {
    final call = _Call('fetchProducts', {'limit': limit, 'skip': skip, 'sortBy': sortBy, 'order': order});
    calls.add(call);
    return _resultForCall(call);
  }

  @override
  Future<ProductListResult> search(
    String query, {
    required int limit,
    required int skip,
    required String sortBy,
    required String order,
  }) async {
    final call = _Call('search', {'query': query, 'limit': limit, 'skip': skip, 'sortBy': sortBy, 'order': order});
    calls.add(call);
    return _resultForCall(call);
  }

  @override
  Future<ProductListResult> byCategory(
    String category, {
    required int limit,
    required int skip,
    required String sortBy,
    required String order,
  }) async {
    final call = _Call('byCategory', {'category': category, 'limit': limit, 'skip': skip, 'sortBy': sortBy, 'order': order});
    calls.add(call);
    return _resultForCall(call);
  }

  @override
  Future<List<String>> fetchCategories() async => ['smartphones', 'laptops'];

  @override
  Future<Product> fetchById(int id) async => _sampleProduct(id);
}

Product _sampleProduct(int id) => Product(
      id: id,
      title: 'Product $id',
      description: 'desc',
      category: 'test',
      price: 10 + id.toDouble(),
      discountPercentage: 0,
      rating: 4,
      stock: 5,
      brand: 'Test',
      thumbnail: '',
      images: const [],
    );

ProductListResult _result(_Call call, {required int total}) {
  final limit = call.args['limit'] as int;
  final skip = call.args['skip'] as int;
  final remaining = (total - skip).clamp(0, total);
  final count = limit == 0 ? total : (limit < remaining ? limit : remaining);
  return ProductListResult(
    products: List.generate(count, (i) => _sampleProduct(skip + i)),
    total: total,
    skip: skip,
    limit: limit,
  );
}

void main() {
  ProviderContainer buildContainer(_FakeProductRepository repo) {
    final container = ProviderContainer(overrides: [productRepositoryProvider.overrideWithValue(repo)]);
    addTearDown(container.dispose);
    return container;
  }

  test('initial load calls the base products endpoint with a 20-item page', () async {
    final repo = _FakeProductRepository((call) => _result(call, total: 40));
    final container = buildContainer(repo);

    final state = await container.read(productListProvider.future);

    expect(repo.calls.single.method, 'fetchProducts');
    expect(state.products, hasLength(20));
    expect(state.hasMore, isTrue);
  });

  test('setSearchQuery switches to the search endpoint and clears category', () async {
    final repo = _FakeProductRepository((call) => _result(call, total: 5));
    final container = buildContainer(repo);
    await container.read(productListProvider.future);
    await container.read(productListProvider.notifier).setCategory('smartphones');

    await container.read(productListProvider.notifier).setSearchQuery('phone');

    final lastCall = repo.calls.last;
    expect(lastCall.method, 'search');
    expect(lastCall.args['query'], 'phone');
    expect(container.read(productListProvider).value?.filters.category, isNull);
  });

  test('setCategory switches to the category endpoint and clears search', () async {
    final repo = _FakeProductRepository((call) => _result(call, total: 5));
    final container = buildContainer(repo);
    await container.read(productListProvider.future);
    await container.read(productListProvider.notifier).setSearchQuery('phone');

    await container.read(productListProvider.notifier).setCategory('smartphones');

    final lastCall = repo.calls.last;
    expect(lastCall.method, 'byCategory');
    expect(lastCall.args['category'], 'smartphones');
    expect(container.read(productListProvider).value?.filters.searchQuery, '');
  });

  test('a price filter fetches everything once and paginates locally', () async {
    final repo = _FakeProductRepository((call) => _result(call, total: 30));
    final container = buildContainer(repo);
    await container.read(productListProvider.future);

    await container.read(productListProvider.notifier).setPriceRange(minPrice: 0, maxPrice: 999999);
    final callsAfterFilter = repo.calls.length;
    expect(repo.calls.last.args['limit'], 0); // asked for everything up front

    await container.read(productListProvider.notifier).loadMore();

    // loadMore() must not hit the network again while a price filter is active.
    expect(repo.calls.length, callsAfterFilter);
    expect(container.read(productListProvider).value?.products.length, 30);
  });

  test('loadMore without a price filter requests the next skip', () async {
    final repo = _FakeProductRepository((call) => _result(call, total: 50));
    final container = buildContainer(repo);
    await container.read(productListProvider.future);

    await container.read(productListProvider.notifier).loadMore();

    expect(repo.calls.last.args['skip'], 20);
  });
}
