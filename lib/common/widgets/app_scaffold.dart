import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../features/cart/providers/cart_provider.dart';
import '../../features/cart/screens/cart_screen.dart';

/// Every authenticated screen wraps its content in this so the cart
/// button (and its item-count badge) exists in exactly one place in the
/// code, instead of being copy-pasted into every screen's AppBar.
class AppScaffold extends ConsumerWidget {
  const AppScaffold({super.key, required this.title, required this.body, this.floatingActionButton});

  final String title;
  final Widget body;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartQuantity = ref.watch(cartProvider).value?.totalQuantity ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Cart',
                icon: const Icon(Icons.shopping_cart_outlined),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen())),
              ),
              if (cartQuantity > 0)
                Positioned(top: 8, right: 8, child: _CartBadge(count: cartQuantity)),
            ],
          ),
        ],
      ),
      body: body,
      floatingActionButton: floatingActionButton,
    );
  }
}

class _CartBadge extends StatelessWidget {
  const _CartBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.error, borderRadius: BorderRadius.circular(8)),
      child: Text('$count', style: TextStyle(color: Theme.of(context).colorScheme.onError, fontSize: 11)),
    );
  }
}
