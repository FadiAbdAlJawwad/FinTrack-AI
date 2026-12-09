import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/providers/database_providers.dart';
import '../../../../domain/categories/category.dart';
import '../../../../domain/categories/category_rules.dart';
import '../../../../domain/categories/category_store.dart';
import '../../../../domain/categories/delete_category_result.dart';
import '../../../../domain/persistence/unit_of_work.dart';

/// D7: defaults in the fixed id order, then custom categories A→Z (lowercased name.value, ties by id).
List<Category> orderForDisplay(Iterable<Category> categories) =>
    throw UnimplementedError('C5c');

/// AC-13.1, AC-13.2, D7: non-deleted categories of one type, in display order.
final categoriesProvider = StreamProvider.autoDispose
    .family<List<Category>, CategoryType>(
      (ref, type) => throw UnimplementedError('C5c'),
    );

class CategoryActions {
  CategoryActions(this._uow, this._store, this._newId);

  // ignore: unused_field
  final UnitOfWork _uow;
  // ignore: unused_field
  final CategoryStore _store;
  // ignore: unused_field
  final String Function() _newId;

  /// AC-13.3, AC-13.7, I-12, D11: one UnitOfWork.run — activeNames(type), validateNewCategory, then create when valid; nothing written when invalid.
  Future<NewCategoryValidation> create({
    required String name,
    required CategoryType type,
    required Iterable<String> reservedNames,
  }) {
    throw UnimplementedError('C5c');
  }

  /// AC-13.4, AC-13.5, D9: UnitOfWork.run(store.deleteCustom(id)); typed result as is.
  Future<DeleteCategoryResult> delete(String id) {
    throw UnimplementedError('C5c');
  }
}

final categoryActionsProvider = FutureProvider.autoDispose<CategoryActions>((
  ref,
) async {
  final uow = await ref.watch(unitOfWorkProvider.future);
  final store = await ref.watch(categoryStoreProvider.future);
  final newId = ref.watch(categoryIdProvider);

  return CategoryActions(uow, store, newId);
});
