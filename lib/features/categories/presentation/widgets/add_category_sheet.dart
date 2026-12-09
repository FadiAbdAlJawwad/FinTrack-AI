import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/constant/color_manager.dart';
import '../../../../core/extension/app_sizes.dart';
import '../../../../core/extension/text_style_extension.dart';
import '../../../../core/l10n/message_id.dart';
import '../../../../core/widgets/bottom_sheet_drag_handle.dart';
import '../../../../domain/categories/category.dart';
import '../../../../domain/categories/category_rules.dart';
import '../state/categories_providers.dart';
import '../utils/category_field_error_text.dart';
import '../utils/category_texts.dart';

Future<void> showAddCategorySheet(BuildContext context, CategoryType type) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => AddCategorySheet(type: type),
  );
}

/// AC-13.3, AC-13.7, D8: one name field; create via categoryActionsProvider with reservedCategoryNames(type); field error under the name; closes on success; unexpected error → MSG-16 snackbar.
class AddCategorySheet extends HookConsumerWidget {
  const AddCategorySheet({super.key, required this.type});

  final CategoryType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nameController = useTextEditingController(text: '');
    final error = useState<CategoryFieldError?>(null);
    final isPending = useState(false);

    Future<void> handleSave() async {
      if (isPending.value) return;
      isPending.value = true;
      try {
        final actions = await ref.read(categoryActionsProvider.future);
        final result = await actions.create(
          name: nameController.text,
          type: type,
          reservedNames: reservedCategoryNames(type),
        );
        switch (result) {
          case ValidNewCategory():
            if (context.mounted) Navigator.pop(context);
          case InvalidNewCategory(error: final catError):
            error.value = catError;
        }
      } catch (e) {
        debugPrint(e.runtimeType.toString());
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(messageText(context.loc, MessageId.msg16))),
          );
        }
      } finally {
        if (context.mounted) {
          isPending.value = false;
        }
      }
    }

    final outlineColor = Theme.of(context).colorScheme.outlineVariant;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: outlineColor),
    );

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: EdgeInsetsDirectional.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const BottomSheetDragHandle(),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.loc.addCategoryTitle,
                  style: context.labelLarge.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              context.loc.categoryNameLabel,
              style: context.labelSmall.copyWith(
                color: ColorManager.secondaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: nameController,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => handleSave(),
              decoration: InputDecoration(
                hintText: context.loc.categoryNameHint,
                hintStyle: context.labelMedium.copyWith(
                  color: ColorManager.secondaryColor,
                ),
                filled: true,
                fillColor: Theme.of(context).scaffoldBackgroundColor,
                border: border,
                enabledBorder: border,
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: ColorManager.primaryBlue,
                    width: 1.5,
                  ),
                ),
                errorText: error.value == null
                    ? null
                    : categoryFieldErrorText(context.loc, error.value!),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: isPending.value ? null : handleSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColorManager.primaryBlue,
                  disabledBackgroundColor: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.05),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Opacity(
                      opacity: isPending.value ? 0.0 : 1.0,
                      child: Text(
                        context.loc.createCategory,
                        style: context.labelLarge.copyWith(
                          color: ColorManager.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (isPending.value)
                      const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          color: ColorManager.white,
                          strokeWidth: 2.5,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
