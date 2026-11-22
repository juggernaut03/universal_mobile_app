// lib/presentation/features/banner_targets/multi_category_screen.dart
//
// Landing screen for a banner whose action links to more than one category
// (admin panel's multi-select "Action Value" picker on a `category` banner).
// A single-category banner still goes straight to
// /subcategory/:categoryId/:deptId/:categoryName; this only exists for the
// `category_ids_multi/<ids>` redirect shape, and each tile here pushes that
// same unchanged route.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/cached_network_image_widget.dart';
import '../../../data/models/category_model.dart';
import '../../../di/repository_providers.dart';
import '../../providers/outlet_provider.dart';

class MultiCategoryBannerScreen extends ConsumerStatefulWidget {
  final List<String> categoryIds;

  const MultiCategoryBannerScreen({super.key, required this.categoryIds});

  @override
  ConsumerState<MultiCategoryBannerScreen> createState() =>
      _MultiCategoryBannerScreenState();
}

class _MultiCategoryBannerScreenState
    extends ConsumerState<MultiCategoryBannerScreen> {
  bool _isLoading = true;
  List<CategoryModel> _categories = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCategories());
  }

  Future<void> _loadCategories() async {
    final storeCode =
        ref.read(selectedOutletProvider).valueOrNull?.storeCode ?? '';

    final categories = await ref
        .read(categoryRepositoryProvider)
        .getCategoriesByIds(widget.categoryIds, storeCode);

    if (!mounted) return;
    setState(() {
      _categories = categories;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Categories'),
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

    if (_categories.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Text(
            'These categories are no longer available.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisExtent: 130,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6,
      ),
      itemCount: _categories.length,
      itemBuilder: (context, index) => _buildCategoryCard(_categories[index]),
    );
  }

  // Matches PopularCategoryWidget._buildCategoryCard's look, driven by a
  // CategoryModel instead of a popular-category section item.
  Widget _buildCategoryCard(CategoryModel category) {
    return GestureDetector(
      onTap: () {
        context.push(
          '/subcategory/${category.categoryId}/${category.departmentId}/${Uri.encodeComponent(category.categoryName)}',
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            height: 90,
            width: double.infinity,
            child: CachedNetworkImageWidget(
              imageUrl: category.imageLink,
              cacheKey: 'category_${category.categoryId}',
              fit: BoxFit.contain,
              errorWidget: Icon(
                Icons.image_not_supported_outlined,
                color: Colors.grey.shade400,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            category.categoryName,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
