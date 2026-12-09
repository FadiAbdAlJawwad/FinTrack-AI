import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../domain/categories/category.dart';

Future<void> showAddCategorySheet(BuildContext context, CategoryType type) {
  throw UnimplementedError('C5d');
}

/// AC-13.3, AC-13.7, D8: one name field; create via categoryActionsProvider with reservedCategoryNames(type); field error under the name; closes on success; unexpected error → MSG-16 snackbar.
class AddCategorySheet extends HookConsumerWidget {
  const AddCategorySheet({super.key, required this.type});

  final CategoryType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    throw UnimplementedError('C5d');
  }
}
