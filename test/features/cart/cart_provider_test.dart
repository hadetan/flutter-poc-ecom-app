import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_poc/features/auth/providers/auth_provider.dart';
import 'package:flutter_poc/features/cart/data/cart_repository.dart';
import 'package:flutter_poc/features/cart/providers/cart_provider.dart';
import 'package:flutter_poc/models/cart.dart';
import 'package:flutter_poc/models/cart_item.dart';
import 'package:flutter_poc/models/cart_line_request.dart';
import 'package:flutter_poc/models/product.dart';
import 'package:flutter_poc/models/user.dart';

const _testUser = User(id: 1, username: 'emilys', email: 'e@x.com', firstName: 'Emily', lastName: 'Johnson', image: '');

class _FixedAuthNotifier extends AuthNotifier {
  _FixedAuthNotifier(this._user);
  final User _user;

  @override
  Future<User?> build() async => _user;
}

class _CreateCall {
  _CreateCall(this.userId, this.products);
  final int userId;
  final List<CartLineRequest> products;
}

class _UpdateCall {
  _UpdateCall(this.cartId, this.products, this.merge);
  final int cartId;
  final List<CartLineRequest> products;
  final bool merge;
}

class _FakeCartRepository implements CartRepository {
  final List<_CreateCall> createCalls = [];
  final List<_UpdateCall> updateCalls = [];
  final List<int> deleteCalls = [];
  final Map<int, List<CartLineRequest>> _linesByCartId = {};
  int _nextCartId = 500;

  @override
  Future<Cart> createCart({required int userId, required List<CartLineRequest> products}) async {
    createCalls.add(_CreateCall(userId, products));
    final cartId = _nextCartId++;
    _linesByCartId[cartId] = List.of(products);
    return _cartFrom(cartId, _linesByCartId[cartId]!);
  }

  @override
  Future<Cart> updateCart({
    required int cartId,
    required List<CartLineRequest> products,
    required bool merge,
  }) async {
    updateCalls.add(_UpdateCall(cartId, products, merge));
    final List<CartLineRequest> newLines;
    if (merge) {
      final existing = List.of(_linesByCartId[cartId] ?? const <CartLineRequest>[]);
      for (final incoming in products) {
        final index = existing.indexWhere((line) => line.productId == incoming.productId);
        if (index >= 0) {
          existing[index] = incoming;
        } else {
          existing.add(incoming);
        }
      }
      newLines = existing;
    } else {
      newLines = List.of(products);
    }
    _linesByCartId[cartId] = newLines;
    return _cartFrom(cartId, newLines);
  }

  @override
  Future<void> deleteCart(int cartId) async {
    deleteCalls.add(cartId);
  }

  Cart _cartFrom(int id, List<CartLineRequest> products) {
    final items = products
        .map((p) => CartItem(
              productId: p.productId,
              title: 'Product ${p.productId}',
              price: 10,
              quantity: p.quantity,
              total: 10 * p.quantity.toDouble(),
              discountedTotal: 10 * p.quantity.toDouble(),
              thumbnail: '',
            ))
        .toList();
    return Cart(
      id: id,
      items: items,
      total: items.fold(0, (sum, i) => sum + i.total),
      discountedTotal: items.fold(0, (sum, i) => sum + i.discountedTotal),
      totalQuantity: items.fold(0, (sum, i) => sum + i.quantity),
    );
  }
}

Product _product({required int id}) => Product(
      id: id,
      title: 'Product $id',
      description: 'desc',
      category: 'test',
      price: 10,
      discountPercentage: 0,
      rating: 4.5,
      stock: 10,
      brand: 'Test',
      thumbnail: '',
      images: const [],
    );

void main() {
  Future<ProviderContainer> buildContainer(_FakeCartRepository repo) async {
    final container = ProviderContainer(overrides: [
      authProvider.overrideWith(() => _FixedAuthNotifier(_testUser)),
      cartRepositoryProvider.overrideWithValue(repo),
    ]);
    addTearDown(container.dispose);
    // Pre-initialize authProvider
    await container.read(authProvider.future);
    return container;
  }

  test('adding the first item creates a new cart', () async {
    final repo = _FakeCartRepository();
    final container = await buildContainer(repo);
    await container.read(cartProvider.future);

    await container.read(cartProvider.notifier).addItem(_product(id: 1), quantity: 2);

    expect(repo.createCalls, hasLength(1));
    expect(repo.createCalls.single.products.single.quantity, 2);
    expect(container.read(cartProvider).value?.totalQuantity, 2);
  });

  test('adding an item that already exists sends the new total quantity', () async {
    final repo = _FakeCartRepository();
    final container = await buildContainer(repo);
    await container.read(cartProvider.future);
    await container.read(cartProvider.notifier).addItem(_product(id: 1), quantity: 2);

    await container.read(cartProvider.notifier).addItem(_product(id: 1), quantity: 3);

    // merge:true replaces rather than sums server-side, so the notifier
    // must send 2 + 3 = 5, not just 3.
    expect(repo.updateCalls.single.merge, isTrue);
    expect(repo.updateCalls.single.products.single.quantity, 5);
  });

  test('updateQuantity sends a single-line merge:true request', () async {
    final repo = _FakeCartRepository();
    final container = await buildContainer(repo);
    await container.read(cartProvider.future);
    await container.read(cartProvider.notifier).addItem(_product(id: 1), quantity: 1);

    await container.read(cartProvider.notifier).updateQuantity(1, 7);

    expect(repo.updateCalls.last.merge, isTrue);
    expect(repo.updateCalls.last.products.single.quantity, 7);
  });

  test('removing one of several items sends merge:false with the rest', () async {
    final repo = _FakeCartRepository();
    final container = await buildContainer(repo);
    await container.read(cartProvider.future);
    await container.read(cartProvider.notifier).addItem(_product(id: 1), quantity: 1);
    await container.read(cartProvider.notifier).addItem(_product(id: 2), quantity: 1);

    await container.read(cartProvider.notifier).removeItem(1);

    final lastUpdate = repo.updateCalls.last;
    expect(lastUpdate.merge, isFalse);
    expect(lastUpdate.products.map((p) => p.productId), [2]);
  });

  test('removing the last item deletes the cart instead of updating it', () async {
    final repo = _FakeCartRepository();
    final container = await buildContainer(repo);
    await container.read(cartProvider.future);
    await container.read(cartProvider.notifier).addItem(_product(id: 1), quantity: 1);

    await container.read(cartProvider.notifier).removeItem(1);

    expect(repo.deleteCalls, hasLength(1));
    expect(container.read(cartProvider).value?.isEmpty, isTrue);
  });

  test('clear deletes the remote cart and resets local state', () async {
    final repo = _FakeCartRepository();
    final container = await buildContainer(repo);
    await container.read(cartProvider.future);
    await container.read(cartProvider.notifier).addItem(_product(id: 1), quantity: 1);

    await container.read(cartProvider.notifier).clear();

    expect(repo.deleteCalls, hasLength(1));
    expect(container.read(cartProvider).value, Cart.empty);
  });
}
