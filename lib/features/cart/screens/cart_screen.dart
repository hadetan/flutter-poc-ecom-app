import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/widgets/error_view.dart';
import '../../../common/widgets/loading_view.dart';
import '../providers/cart_provider.dart';
import '../widgets/cart_item_tile.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartAsync = ref.watch(cartProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your cart'),
        actions: [
          if (cartAsync.value?.isEmpty == false)
            IconButton(
              tooltip: 'Clear cart',
              icon: const Icon(Icons.remove_shopping_cart_outlined),
              onPressed: () => ref.read(cartProvider.notifier).clear(),
            ),
        ],
      ),
      body: cartAsync.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(message: error.toString(), onRetry: () => ref.invalidate(cartProvider)),
        data: (cart) => cart.isEmpty
            ? const Center(child: Text('Your cart is empty.'))
            : Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      itemCount: cart.items.length,
                      itemBuilder: (context, index) {
                        final item = cart.items[index];
                        return CartItemTile(
                          item: item,
                          onIncrement: () =>
                              ref.read(cartProvider.notifier).updateQuantity(item.productId, item.quantity + 1),
                          onDecrement: item.quantity > 1
                              ? () => ref.read(cartProvider.notifier).updateQuantity(item.productId, item.quantity - 1)
                              : () => ref.read(cartProvider.notifier).removeItem(item.productId),
                          onRemove: () => ref.read(cartProvider.notifier).removeItem(item.productId),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total'),
                        Text('\$${cart.discountedTotal.toStringAsFixed(2)}', style: Theme.of(context).textTheme.titleLarge),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
