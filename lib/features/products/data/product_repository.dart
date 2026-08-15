import 'package:dio/dio.dart';

import '../../../core/error/app_exception.dart';
import '../../../models/product.dart';
import '../../../models/product_list_result.dart';

abstract class ProductRepository {
  Future<ProductListResult> fetchProducts({required int limit, required int skip, required String sortBy, required String order});
  Future<ProductListResult> search(String query, {required int limit, required int skip, required String sortBy, required String order});
  Future<ProductListResult> byCategory(String category, {required int limit, required int skip, required String sortBy, required String order});
  Future<List<String>> fetchCategories();
  Future<Product> fetchById(int id);
}

class DioProductRepository implements ProductRepository {
  DioProductRepository(this._dio);

  final Dio _dio;

  @override
  Future<ProductListResult> fetchProducts({
    required int limit,
    required int skip,
    required String sortBy,
    required String order,
  }) {
    return _getList('/products', {'limit': limit, 'skip': skip, 'sortBy': sortBy, 'order': order});
  }

  @override
  Future<ProductListResult> search(
    String query, {
    required int limit,
    required int skip,
    required String sortBy,
    required String order,
  }) {
    return _getList('/products/search', {'q': query, 'limit': limit, 'skip': skip, 'sortBy': sortBy, 'order': order});
  }

  @override
  Future<ProductListResult> byCategory(
    String category, {
    required int limit,
    required int skip,
    required String sortBy,
    required String order,
  }) {
    return _getList('/products/category/$category', {'limit': limit, 'skip': skip, 'sortBy': sortBy, 'order': order});
  }

  Future<ProductListResult> _getList(String path, Map<String, dynamic> query) async {
    try {
      final response = await _dio.get(path, queryParameters: query);
      return ProductListResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw AppException(_messageFor(e));
    }
  }

  @override
  Future<List<String>> fetchCategories() async {
    try {
      final response = await _dio.get('/products/category-list');
      return (response.data as List<dynamic>).map((e) => e as String).toList();
    } on DioException catch (e) {
      throw AppException(_messageFor(e));
    }
  }

  @override
  Future<Product> fetchById(int id) async {
    try {
      final response = await _dio.get('/products/$id');
      return Product.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw AppException(_messageFor(e));
    }
  }

  String _messageFor(DioException e) {
    if (e.response?.statusCode == 404) return 'Product not found.';
    return 'Could not reach the server. Please try again.';
  }
}
