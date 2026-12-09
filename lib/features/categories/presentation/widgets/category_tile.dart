import 'package:flutter/material.dart';

import '../../../../core/extension/app_sizes.dart';
import '../../../../domain/categories/category.dart';
import '../utils/category_texts.dart';

/// AC-13.1, AC-13.5: shows categoryDisplayName; a delete button (key `ValueKey('category-delete-<id>')`) only when the category is custom.
class CategoryTile extends StatelessWidget {
  const CategoryTile({
    super.key,
    required this.category,
    required this.onDelete,
  });

  final Category category;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(categoryDisplayName(context.loc, category)),
      trailing: category.isDefault
          ? null
          : IconButton(
              key: ValueKey('category-delete-${category.id}'),
              icon: const Icon(Icons.delete_outline),
              tooltip: context.loc.delete,
              onPressed: onDelete,
            ),
    );
  }
}
