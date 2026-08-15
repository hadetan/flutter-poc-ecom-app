import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_poc/core/error/app_exception.dart';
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

// Mirrors the live API: every createCart() call is independent — there is
// no way to patch a previously-returned cart id, so the fake doesn't track
// any cross-call state either.
class _FakeCartRepository implements CartRepository {
  final List<_CreateCall> createCalls = [];
  final List<int> deleteCalls = [];
  bool deleteShouldFail = false;
  int _nextCartId = 500;

  @override
  Future<Cart> createCart({required int userId, required List<CartLineRequest> products}) async {
    createCalls.add(_CreateCall(userId, products));
    return _cartFrom(_nextCartId++, products);
  }

  @override
  Future<void> deleteCart(int cartId) async {
    deleteCalls.add(cartId);
    if (deleteShouldFail) {
      throw const AppException("Cart with id '500' not found");
    }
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

  test('adding an item that already exists resends the full list with the new total quantity', () async {
    final repo = _FakeCartRepository();
    final container = await buildContainer(repo);
    await container.read(cartProvider.future);
    await container.read(cartProvider.notifier).addItem(_product(id: 1), quantity: 2);

    await container.read(cartProvider.notifier).addItem(_product(id: 1), quantity: 3);

    // No PUT/merge exists for this API in practice (see class comment on
    // CartNotifier) — every mutation resends the whole list, so this must
    // be a single line with 2 + 3 = 5, not a duplicate line or just 3.
    expect(repo.createCalls, hasLength(2));
    final secondCall = repo.createCalls.last;
    expect(secondCall.products, hasLength(1));
    expect(secondCall.products.single.quantity, 5);
  });

  test('adding a second, different item resends the list with both lines', () async {
    final repo = _FakeCartRepository();
    final container = await buildContainer(repo);
    await container.read(cartProvider.future);
    await container.read(cartProvider.notifier).addItem(_product(id: 1), quantity: 1);

    await container.read(cartProvider.notifier).addItem(_product(id: 2), quantity: 1);

    final secondCall = repo.createCalls.last;
    expect(secondCall.products.map((p) => p.productId), containsAll([1, 2]));
  });

  test('updateQuantity resends the list with the updated quantity for that line', () async {
    final repo = _FakeCartRepository();
    final container = await buildContainer(repo);
    await container.read(cartProvider.future);
    await container.read(cartProvider.notifier).addItem(_product(id: 1), quantity: 1);

    await container.read(cartProvider.notifier).updateQuantity(1, 7);

    expect(repo.createCalls.last.products.single.quantity, 7);
  });

  test('removing one of several items resends the list without it', () async {
    final repo = _FakeCartRepository();
    final container = await buildContainer(repo);
    await container.read(cartProvider.future);
    await container.read(cartProvider.notifier).addItem(_product(id: 1), quantity: 1);
    await container.read(cartProvider.notifier).addItem(_product(id: 2), quantity: 1);

    await container.read(cartProvider.notifier).removeItem(1);

    expect(repo.createCalls.last.products.map((p) => p.productId), [2]);
  });

  test('removing the last item deletes the cart instead of recreating it', () async {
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

  test('clear resets local state even when the delete call fails', () async {
    // The live API never actually persists a POST-created cart, so
    // deleting it almost always 404s — clear() must not let that failure
    // propagate or leave the cart looking non-empty.
    final repo = _FakeCartRepository()..deleteShouldFail = true;
    final container = await buildContainer(repo);
    await container.read(cartProvider.future);
    await container.read(cartProvider.notifier).addItem(_product(id: 1), quantity: 1);

    await container.read(cartProvider.notifier).clear();

    expect(repo.deleteCalls, hasLength(1));
    expect(container.read(cartProvider).value, Cart.empty);
    expect(container.read(cartProvider).hasError, isFalse);
  });
}
