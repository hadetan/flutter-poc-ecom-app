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

  // DummyJSON fabricates a fresh id in every POST /carts/add response but
  // never actually stores it — confirmed against the live API: a follow-up
  // PUT or DELETE on that id always 404s. So there is no real "update this
  // cart" operation available to us. Every mutation instead resends the
  // whole desired product list as a brand-new POST, which is the only
  // call that reliably succeeds. We keep the last returned id only so
  // clear() has something to demonstrate DELETE against.
  int? _cartId;

  Future<void> addItem(Product product, {int quantity = 1}) async {
    final lines = _currentLines();
    final index = lines.indexWhere((line) => line.productId == product.id);
    if (index == -1) {
      lines.add(CartLineRequest(productId: product.id, quantity: quantity));
    } else {
      lines[index] = CartLineRequest(productId: product.id, quantity: lines[index].quantity + quantity);
    }
    await _resend(lines);
  }

  Future<void> updateQuantity(int productId, int quantity) async {
    final lines = _currentLines();
    final index = lines.indexWhere((line) => line.productId == productId);
    if (index == -1) return;
    lines[index] = CartLineRequest(productId: productId, quantity: quantity);
    await _resend(lines);
  }

  Future<void> removeItem(int productId) async {
    final lines = _currentLines()..removeWhere((line) => line.productId == productId);
    if (lines.isEmpty) {
      await clear();
      return;
    }
    await _resend(lines);
  }

  Future<void> clear() async {
    final idToDelete = _cartId;
    _cartId = null;
    state = const AsyncData(Cart.empty);
    if (idToDelete == null) return;
    try {
      await ref.read(cartRepositoryProvider).deleteCart(idToDelete);
    } catch (_) {
      // Expected: this id was never actually persisted server-side (see
      // the class comment), so the delete call almost always 404s. Local
      // state has already been cleared regardless — we call this purely
      // to demonstrate the endpoint, not because the app depends on it.
    }
  }

  List<CartLineRequest> _currentLines() {
    final current = state.value ?? Cart.empty;
    return current.items.map((item) => CartLineRequest(productId: item.productId, quantity: item.quantity)).toList();
  }

  Future<void> _resend(List<CartLineRequest> lines) async {
    state = const AsyncLoading<Cart>().copyWithPrevious(state);
    try {
      final userId = ref.read(authProvider).value!.id;
      final cart = await ref.read(cartRepositoryProvider).createCart(userId: userId, products: lines);
      _cartId = cart.id;
      state = AsyncData(cart);
    } catch (err, stack) {
      state = AsyncError<Cart>(err, stack).copyWithPrevious(state);
    }
  }
}

final cartProvider = AsyncNotifierProvider<CartNotifier, Cart>(CartNotifier.new);
