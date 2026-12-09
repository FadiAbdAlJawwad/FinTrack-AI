import 'package:flutter/material.dart';

import '../../../../domain/categories/category.dart';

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
    throw UnimplementedError('C5d');
  }
}
