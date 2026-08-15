import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/widgets/app_scaffold.dart';
import '../../../common/widgets/error_view.dart';
import '../../../common/widgets/loading_view.dart';
import '../providers/product_list_provider.dart';
import '../widgets/product_card.dart';
import '../widgets/product_filters_bar.dart';
import 'product_details_screen.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  // Fires loadMore() a little before the user hits the very bottom, so
  // the next page is ready before the scroll runs out.
  void _onScroll() {
    final threshold = _scrollController.position.maxScrollExtent - 200;
    if (_scrollController.position.pixels >= threshold) {
      ref.read(productListProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsState = ref.watch(productListProvider);

    return AppScaffold(
      title: 'Products',
      body: Column(
        children: [
          const ProductFiltersBar(),
          Expanded(
            child: productsState.when(
              loading: () => const LoadingView(),
              error: (error, _) => ErrorView(
                message: error.toString(),
                onRetry: () => ref.read(productListProvider.notifier).refresh(),
              ),
              data: (state) => RefreshIndicator(
                onRefresh: () => ref.read(productListProvider.notifier).refresh(),
                child: state.products.isEmpty
                    ? ListView(
                        // ListView (not a bare Center) so pull-to-refresh
                        // still works when the result set is empty.
                        children: const [
                          SizedBox(height: 120),
                          Center(child: Text('No products match these filters.')),
                        ],
                      )
                    : GridView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(12),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.62,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: state.products.length + (state.hasMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= state.products.length) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          final product = state.products[index];
                          return ProductCard(
                            product: product,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => ProductDetailsScreen(productId: product.id)),
                            ),
                          );
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
