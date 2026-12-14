import 'package:flutter/material.dart';

import '../../../../core/extension/app_sizes.dart';
import '../../../../core/l10n/category_display_name.dart';
import '../../../../core/widgets/app_chip_selector.dart';
import '../../../../domain/categories/category.dart';

class CategorySelector extends StatelessWidget {
  final List<Category> categories;
  final String? selectedCategoryId;
  final ValueChanged<String> onSelect;

  const CategorySelector({
    super.key,
    this.selectedCategoryId,
    required this.categories,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return AppChipSelector<Category>(
      items: categories,
      isSelected: (category) => selectedCategoryId == category.id,
      labelBuilder: (category) => categoryDisplayName(context.loc, category),
      onSelect: (category) => onSelect(category.id),
    );
  }
}
