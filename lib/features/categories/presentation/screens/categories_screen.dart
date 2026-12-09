import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/constant/color_manager.dart';
import '../../../../core/extension/app_sizes.dart';
import '../../../../core/l10n/message_id.dart';
import '../../../../core/providers/session_providers.dart';
import '../../../../domain/categories/category.dart';
import '../../../../domain/categories/delete_category_result.dart';
import '../state/categories_providers.dart';
import '../widgets/add_category_sheet.dart';
import '../widgets/category_tile.dart';
import '../widgets/delete_category_dialog.dart';

/// AC-13.1, AC-13.4, AC-13.5, D7–D10: two tabs (expense, income); list from categoriesProvider; FAB opens the add sheet for the current tab; delete only on custom rows after confirmation; MSG-16 + retry when ensureDefaultCategoriesProvider fails.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seed = ref.watch(ensureDefaultCategoriesProvider);

    if (seed.hasError) {
      return Scaffold(
        appBar: AppBar(
          title: Text(context.loc.categoriesTitle),
          centerTitle: true,
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(messageText(context.loc, MessageId.msg16)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () =>
                    ref.invalidate(ensureDefaultCategoriesProvider),
                child: Text(context.loc.retry),
              ),
            ],
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.loc.categoriesTitle),
          centerTitle: true,
          bottom: TabBar(
            tabs: [
              Tab(text: context.loc.expense),
              Tab(text: context.loc.income),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _CategoryList(type: CategoryType.expense),
            _CategoryList(type: CategoryType.income),
          ],
        ),
        floatingActionButton: Builder(
          builder: (builderContext) => FloatingActionButton(
            onPressed: () {
              final tabIndex = DefaultTabController.of(builderContext).index;
              final type = tabIndex == 0
                  ? CategoryType.expense
                  : CategoryType.income;
              showAddCategorySheet(builderContext, type);
            },
            backgroundColor: ColorManager.primaryBlue,
            foregroundColor: ColorManager.white,
            child: const Icon(Icons.add),
          ),
        ),
      ),
    );
  }
}

class _CategoryList extends ConsumerWidget {
  const _CategoryList({required this.type});

  final CategoryType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(categoriesProvider(type))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) {
            debugPrint(e.runtimeType.toString());
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(messageText(context.loc, MessageId.msg16)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => ref.invalidate(categoriesProvider(type)),
                    child: Text(context.loc.retry),
                  ),
                ],
              ),
            );
          },
          data: (categories) => ListView.builder(
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              return CategoryTile(
                category: category,
                onDelete: () => _delete(context, ref, category),
              );
            },
          ),
        );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Category category,
  ) async {
    if (!await confirmDeleteCategory(context)) return;
    try {
      final actions = await ref.read(categoryActionsProvider.future);
      final result = await actions.delete(category.id);
      if (result case DeleteCategoryRejected(
        error: DeleteCategoryError.isDefault,
      )) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(messageText(context.loc, MessageId.msg16))),
          );
        }
      }
    } catch (e) {
      debugPrint(e.runtimeType.toString());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(messageText(context.loc, MessageId.msg16))),
        );
      }
    }
  }
}
