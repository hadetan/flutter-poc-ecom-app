import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../models/cart.dart';
import '../../../models/cart_line_request.dart';
import '../../../models/product.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/cart_repository.dart';

final cartRepositoryProvider = Provider<CartRepository>((ref) {
  return DioCartRepository(ref.watch(dioProvider));
});

class CartNotifier extends AsyncNotifier<Cart> {
  @override
  Future<Cart> build() async => Cart.empty;

  int? _cartId;

  Future<void> addItem(Product product, {int quantity = 1}) async {
    final current = state.value ?? Cart.empty;
    var existingQuantity = 0;
    for (final item in current.items) {
      if (item.productId == product.id) {
        existingQuantity = item.quantity;
        break;
      }
    }
    final newQuantity = existingQuantity + quantity;

    state = const AsyncLoading<Cart>().copyWithPrevious(state);
    try {
      state = AsyncData(await _addItem(product, newQuantity));
    } catch (err, stack) {
      state = AsyncError<Cart>(err, stack).copyWithPrevious(state);
    }
  }

  Future<Cart> _addItem(Product product, int newQuantity) async {
    final repo = ref.read(cartRepositoryProvider);
    if (_cartId == null) {
      final userId = ref.read(authProvider).value!.id;
      final cart = await repo.createCart(
        userId: userId,
        products: [CartLineRequest(productId: product.id, quantity: newQuantity)],
      );
      _cartId = cart.id;
      return cart;
    }
    // merge:true upserts by product id — sending the new total is what
    // makes this behave like "increment", since a bare re-send of the
    // added quantity would overwrite rather than add.
    return repo.updateCart(
      cartId: _cartId!,
      merge: true,
      products: [CartLineRequest(productId: product.id, quantity: newQuantity)],
    );
  }

  Future<void> updateQuantity(int productId, int quantity) async {
    if (_cartId == null) return;

    state = const AsyncLoading<Cart>().copyWithPrevious(state);
    try {
      state = AsyncData(await ref.read(cartRepositoryProvider).updateCart(
            cartId: _cartId!,
            merge: true,
            products: [CartLineRequest(productId: productId, quantity: quantity)],
          ));
    } catch (err, stack) {
      state = AsyncError<Cart>(err, stack).copyWithPrevious(state);
    }
  }

  Future<void> removeItem(int productId) async {
    final current = state.value;
    if (current == null || _cartId == null) return;

    final remainingLines = current.items
        .where((item) => item.productId != productId)
        .map((item) => CartLineRequest(productId: item.productId, quantity: item.quantity))
        .toList();

    if (remainingLines.isEmpty) {
      await clear();
      return;
    }

    state = const AsyncLoading<Cart>().copyWithPrevious(state);
    try {
      // merge:true can only add/update a line, never delete one, so
      // removal has to replace the whole list instead.
      state = AsyncData(
        await ref.read(cartRepositoryProvider).updateCart(cartId: _cartId!, merge: false, products: remainingLines),
      );
    } catch (err, stack) {
      state = AsyncError<Cart>(err, stack).copyWithPrevious(state);
    }
  }

  Future<void> clear() async {
    if (_cartId != null) {
      await ref.read(cartRepositoryProvider).deleteCart(_cartId!);
      _cartId = null;
    }
    state = const AsyncData(Cart.empty);
  }
}

final cartProvider = AsyncNotifierProvider<CartNotifier, Cart>(CartNotifier.new);
