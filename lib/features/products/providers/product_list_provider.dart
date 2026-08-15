import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../models/product.dart';
import '../../../models/product_list_result.dart';
import '../data/product_repository.dart';

const _pageSize = 20;

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return DioProductRepository(ref.watch(dioProvider));
});

class ProductFilters {
  const ProductFilters({
    this.searchQuery = '',
    this.category,
    this.sortBy = 'title',
    this.order = 'asc',
    this.minPrice,
    this.maxPrice,
  });

  final String searchQuery;
  final String? category;
  final String sortBy;
  final String order;
  final double? minPrice;
  final double? maxPrice;

  bool get hasPriceFilter => minPrice != null || maxPrice != null;

  ProductFilters copyWith({String? sortBy, String? order}) {
    return ProductFilters(
      searchQuery: searchQuery,
      category: category,
      sortBy: sortBy ?? this.sortBy,
      order: order ?? this.order,
      minPrice: minPrice,
      maxPrice: maxPrice,
    );
  }
}

class ProductListState {
  const ProductListState({
    required this.products,
    required this.filters,
    required this.hasMore,
    this.isLoadingMore = false,
  });

  final List<Product> products;
  final ProductFilters filters;
  final bool hasMore;
  final bool isLoadingMore;

  ProductListState copyWith({List<Product>? products, bool? hasMore, bool? isLoadingMore}) {
    return ProductListState(
      products: products ?? this.products,
      filters: filters,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class ProductListNotifier extends AsyncNotifier<ProductListState> {
  // Only populated while a price filter is active — holds every item
  // matching the current search/category/sort so loadMore() can page
  // through it locally instead of re-querying the network (DummyJSON has
  // no server-side min/max price parameter).
  List<Product> _priceFilteredPool = [];

  @override
  Future<ProductListState> build() => _load(const ProductFilters());

  Future<ProductListState> _load(ProductFilters filters) async {
    final repo = ref.read(productRepositoryProvider);

    if (filters.hasPriceFilter) {
      final result = await _fetchPage(repo, filters, limit: 0, skip: 0);
      _priceFilteredPool = _applyPriceFilter(result.products, filters);
      final page = _priceFilteredPool.take(_pageSize).toList();
      return ProductListState(products: page, filters: filters, hasMore: _priceFilteredPool.length > page.length);
    }

    _priceFilteredPool = [];
    final result = await _fetchPage(repo, filters, limit: _pageSize, skip: 0);
    return ProductListState(
      products: result.products,
      filters: filters,
      hasMore: result.skip + result.products.length < result.total,
    );
  }

  // Endpoint choice mirrors what the API actually supports: search and
  // category are separate, mutually exclusive endpoints, so the UI never
  // lets both be set at once (see setSearchQuery/setCategory below).
  Future<ProductListResult> _fetchPage(
    ProductRepository repo,
    ProductFilters f, {
    required int limit,
    required int skip,
  }) {
    if (f.searchQuery.isNotEmpty) {
      return repo.search(f.searchQuery, limit: limit, skip: skip, sortBy: f.sortBy, order: f.order);
    }
    if (f.category != null) {
      return repo.byCategory(f.category!, limit: limit, skip: skip, sortBy: f.sortBy, order: f.order);
    }
    return repo.fetchProducts(limit: limit, skip: skip, sortBy: f.sortBy, order: f.order);
  }

  List<Product> _applyPriceFilter(List<Product> products, ProductFilters f) {
    return products.where((p) {
      if (f.minPrice != null && p.price < f.minPrice!) return false;
      if (f.maxPrice != null && p.price > f.maxPrice!) return false;
      return true;
    }).toList();
  }

  Future<void> setSearchQuery(String query) async {
    final current = state.value?.filters ?? const ProductFilters();
    final filters = ProductFilters(
      searchQuery: query,
      category: null, // mutually exclusive with category on this API
      sortBy: current.sortBy,
      order: current.order,
      minPrice: current.minPrice,
      maxPrice: current.maxPrice,
    );
    state = const AsyncLoading<ProductListState>().copyWithPrevious(state);
    try {
      state = AsyncData(await _load(filters));
    } catch (err, stack) {
      state = AsyncError<ProductListState>(err, stack).copyWithPrevious(state);
    }
  }

  Future<void> setCategory(String? category) async {
    final current = state.value?.filters ?? const ProductFilters();
    final filters = ProductFilters(
      searchQuery: '', // mutually exclusive with search
      category: category,
      sortBy: current.sortBy,
      order: current.order,
      minPrice: current.minPrice,
      maxPrice: current.maxPrice,
    );
    state = const AsyncLoading<ProductListState>().copyWithPrevious(state);
    try {
      state = AsyncData(await _load(filters));
    } catch (err, stack) {
      state = AsyncError<ProductListState>(err, stack).copyWithPrevious(state);
    }
  }

  Future<void> setSort({required String sortBy, required String order}) async {
    final current = state.value?.filters ?? const ProductFilters();
    state = const AsyncLoading<ProductListState>().copyWithPrevious(state);
    try {
      state = AsyncData(await _load(current.copyWith(sortBy: sortBy, order: order)));
    } catch (err, stack) {
      state = AsyncError<ProductListState>(err, stack).copyWithPrevious(state);
    }
  }

  Future<void> setPriceRange({double? minPrice, double? maxPrice}) async {
    final current = state.value?.filters ?? const ProductFilters();
    final filters = ProductFilters(
      searchQuery: current.searchQuery,
      category: current.category,
      sortBy: current.sortBy,
      order: current.order,
      minPrice: minPrice,
      maxPrice: maxPrice,
    );
    state = const AsyncLoading<ProductListState>().copyWithPrevious(state);
    try {
      state = AsyncData(await _load(filters));
    } catch (err, stack) {
      state = AsyncError<ProductListState>(err, stack).copyWithPrevious(state);
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));

    if (current.filters.hasPriceFilter) {
      // Already have every matching item locally — just reveal the next slice.
      final nextCount = current.products.length + _pageSize;
      final page = _priceFilteredPool.take(nextCount).toList();
      state = AsyncData(ProductListState(
        products: page,
        filters: current.filters,
        hasMore: _priceFilteredPool.length > page.length,
      ));
      return;
    }

    try {
      final repo = ref.read(productRepositoryProvider);
      final result = await _fetchPage(repo, current.filters, limit: _pageSize, skip: current.products.length);
      state = AsyncData(ProductListState(
        products: [...current.products, ...result.products],
        filters: current.filters,
        hasMore: result.skip + result.products.length < result.total,
      ));
    } catch (_) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
    }
  }

  Future<void> refresh() async {
    final filters = state.value?.filters ?? const ProductFilters();
    state = const AsyncLoading<ProductListState>().copyWithPrevious(state);
    try {
      state = AsyncData(await _load(filters));
    } catch (err, stack) {
      state = AsyncError<ProductListState>(err, stack).copyWithPrevious(state);
    }
  }
}

final productListProvider = AsyncNotifierProvider<ProductListNotifier, ProductListState>(ProductListNotifier.new);
