import 'package:flutter/material.dart';

import '../../../../core/extension/app_sizes.dart';

/// AC-13.4: title deleteCategoryTitle, body deleteCategoryBody, actions cancel and delete; true only when delete is tapped.
Future<bool> confirmDeleteCategory(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.loc.deleteCategoryTitle),
      content: Text(context.loc.deleteCategoryBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.loc.cancel),
        ),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(context.loc.delete),
        ),
      ],
    ),
  );
  return result ?? false;
}
