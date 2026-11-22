// lib/presentation/features/banner_targets/multi_product_screen.dart
//
// Landing screen for a banner whose action links to more than one product
// (admin panel's multi-select "Action Value" picker on a `product` banner).
// A single-product banner still opens SingleProductScreen unchanged; this
// only exists for the `product_details_multi/<codes>` redirect shape.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../data/models/product_model.dart';
import '../../../di/product_providers.dart';
import '../../../domain/usecases/product/get_product_by_code.dart';
import '../../providers/outlet_provider.dart';
import '../../providers/outlet_status_provider.dart';
import '../subcategory/widgets/product_item_widget.dart';

class MultiProductBannerScreen extends ConsumerStatefulWidget {
  final List<String> pCodes;

  const MultiProductBannerScreen({super.key, required this.pCodes});

  @override
  ConsumerState<MultiProductBannerScreen> createState() =>
      _MultiProductBannerScreenState();
}

class _MultiProductBannerScreenState
    extends ConsumerState<MultiProductBannerScreen> {
  bool _isLoading = true;
  List<ProductModel> _products = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProducts());
  }

  Future<void> _loadProducts() async {
    final storeCode =
        ref.read(selectedOutletProvider).valueOrNull?.storeCode ?? '';

    final products = <ProductModel>[];
    const batchSize = 5;
    final codes = widget.pCodes;
    for (var i = 0; i < codes.length; i += batchSize) {
      final batch = codes.skip(i).take(batchSize);
      final results = await Future.wait(batch.map((code) async {
        final result = await ref.read(getProductByCodeUseCaseProvider)(
          GetProductByCodeParams(code: code, storeCode: storeCode),
        );
        final product = result.valueOrNull;
        return product == null ? null : ProductModel.fromEntity(product);
      }));
      products.addAll(results.whereType<ProductModel>());
    }

    if (!mounted) return;
    setState(() {
      _products = products;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Products'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Text(
            'These products are no longer available.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final isCartEnabled = ref.watch(isCartEnabledProvider);
    ref.watch(currentOutletStatusProvider);

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _products.length,
      itemBuilder: (context, index) {
        final product = _products[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          child: ProductItemWidget(
            product: product,
            onAddToCart: () {
              if (isCartEnabled) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${product.productName} added to cart'),
                    duration: const Duration(seconds: 2),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                );
              }
            },
            onToggleFavorite: () {},
          ),
        );
      },
    );
  }
}
