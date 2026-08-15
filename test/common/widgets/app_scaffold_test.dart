import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_poc/common/widgets/app_scaffold.dart';
import 'package:flutter_poc/features/cart/providers/cart_provider.dart';
import 'package:flutter_poc/models/cart.dart';
import 'package:flutter_poc/models/cart_item.dart';

class _FixedCartNotifier extends CartNotifier {
  _FixedCartNotifier(this._cart);
  final Cart _cart;

  @override
  Future<Cart> build() async => _cart;
}

void main() {
  testWidgets('shows the cart icon and no badge when the cart is empty', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: AppScaffold(title: 'Test', body: SizedBox())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });

  testWidgets('shows the item-count badge when the cart has items', (tester) async {
    const cartWithItems = Cart(
      id: 1,
      items: [
        CartItem(productId: 1, title: 'Test', price: 10, quantity: 3, total: 30, discountedTotal: 30, thumbnail: ''),
      ],
      total: 30,
      discountedTotal: 30,
      totalQuantity: 3,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [cartProvider.overrideWith(() => _FixedCartNotifier(cartWithItems))],
        child: const MaterialApp(home: AppScaffold(title: 'Test', body: SizedBox())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3'), findsOneWidget);
  });
}
