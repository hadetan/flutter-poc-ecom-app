import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/categories_provider.dart';
import '../providers/product_list_provider.dart';

class ProductFiltersBar extends ConsumerStatefulWidget {
  const ProductFiltersBar({super.key});

  @override
  ConsumerState<ProductFiltersBar> createState() => _ProductFiltersBarState();
}

class _ProductFiltersBarState extends ConsumerState<ProductFiltersBar> {
  final _searchController = TextEditingController();
  final _minPriceController = TextEditingController();
  final _maxPriceController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  static const _sortOptions = {
    'title_asc': ('Name (A-Z)', 'title', 'asc'),
    'title_desc': ('Name (Z-A)', 'title', 'desc'),
    'price_asc': ('Price (Low to High)', 'price', 'asc'),
    'price_desc': ('Price (High to Low)', 'price', 'desc'),
    'rating_desc': ('Rating', 'rating', 'desc'),
  };

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(productListProvider).value?.filters;
    final categoriesAsync = ref.watch(categoriesProvider);

    return ExpansionTile(
      title: const Text('Search & filters'),
      initiallyExpanded: true,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                decoration: const InputDecoration(labelText: 'Search products', prefixIcon: Icon(Icons.search)),
                onSubmitted: (value) => ref.read(productListProvider.notifier).setSearchQuery(value),
              ),
              const SizedBox(height: 12),
              categoriesAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const SizedBox.shrink(),
                data: (categories) => DropdownButtonFormField<String?>(
                  key: ValueKey(filters?.category),
                  decoration: const InputDecoration(labelText: 'Category'),
                  initialValue: filters?.category,
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All categories')),
                    ...categories.map((c) => DropdownMenuItem(value: c, child: Text(c))),
                  ],
                  onChanged: (value) {
                    _searchController.clear(); // category and search are mutually exclusive
                    ref.read(productListProvider.notifier).setCategory(value);
                  },
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey('${filters?.sortBy}_${filters?.order}'),
                decoration: const InputDecoration(labelText: 'Sort by'),
                initialValue: '${filters?.sortBy ?? 'title'}_${filters?.order ?? 'asc'}',
                items: _sortOptions.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value.$1))).toList(),
                onChanged: (key) {
                  if (key == null) return;
                  final option = _sortOptions[key]!;
                  ref.read(productListProvider.notifier).setSort(sortBy: option.$2, order: option.$3);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _minPriceController,
                      decoration: const InputDecoration(labelText: 'Min price'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _maxPriceController,
                      decoration: const InputDecoration(labelText: 'Max price'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: () => ref.read(productListProvider.notifier).setPriceRange(
                          minPrice: double.tryParse(_minPriceController.text),
                          maxPrice: double.tryParse(_maxPriceController.text),
                        ),
                    child: const Text('Apply'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
