import 'package:dio/dio.dart';

import '../../../core/error/app_exception.dart';
import '../../../models/cart.dart';
import '../../../models/cart_line_request.dart';

abstract class CartRepository {
  Future<Cart> createCart({required int userId, required List<CartLineRequest> products});
  Future<Cart> updateCart({required int cartId, required List<CartLineRequest> products, required bool merge});
  Future<void> deleteCart(int cartId);
}

class DioCartRepository implements CartRepository {
  DioCartRepository(this._dio);

  final Dio _dio;

  @override
  Future<Cart> createCart({required int userId, required List<CartLineRequest> products}) async {
    try {
      final response = await _dio.post('/carts/add', data: {
        'userId': userId,
        'products': products.map((p) => p.toJson()).toList(),
      });
      return Cart.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw AppException(_messageFor(e));
    }
  }

  @override
  Future<Cart> updateCart({
    required int cartId,
    required List<CartLineRequest> products,
    required bool merge,
  }) async {
    try {
      final response = await _dio.put('/carts/$cartId', data: {
        'merge': merge,
        'products': products.map((p) => p.toJson()).toList(),
      });
      return Cart.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw AppException(_messageFor(e));
    }
  }

  @override
  Future<void> deleteCart(int cartId) async {
    try {
      await _dio.delete('/carts/$cartId');
    } on DioException catch (e) {
      throw AppException(_messageFor(e));
    }
  }

  String _messageFor(DioException e) => 'Could not update your cart. Please try again.';
}
