import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/providers/database_providers.dart';
import '../../../../domain/categories/category.dart';
import '../../../../domain/categories/category_rules.dart';
import '../../../../domain/categories/category_store.dart';
import '../../../../domain/categories/delete_category_result.dart';
import '../../../../domain/persistence/unit_of_work.dart';

const _defaultCategoryIds = [
  'def-food',
  'def-transport',
  'def-shopping',
  'def-entertainment',
  'sys-fees',
  'sys-other-expense',
  'def-salary',
  'sys-other-income',
];

/// D7: defaults in the fixed id order, then custom categories A→Z (lowercased name.value, ties by id).
List<Category> orderForDisplay(Iterable<Category> categories) {
  final defaults = <(int, Category)>[];
  final customs = <Category>[];

  for (final c in categories) {
    final index = _defaultCategoryIds.indexOf(c.id);
    if (index != -1) {
      defaults.add((index, c));
    } else {
      customs.add(c);
    }
  }

  defaults.sort((a, b) => a.$1.compareTo(b.$1));
  customs.sort((a, b) {
    final nameCmp = a.name.value.toLowerCase().compareTo(
      b.name.value.toLowerCase(),
    );
    if (nameCmp != 0) return nameCmp;
    return a.id.compareTo(b.id);
  });

  return List.unmodifiable([...defaults.map((e) => e.$2), ...customs]);
}

/// AC-13.1, AC-13.2, D7: non-deleted categories of one type, in display order.
final categoriesProvider = StreamProvider.autoDispose
    .family<List<Category>, CategoryType>((ref, type) async* {
      final store = await ref.watch(categoryStoreProvider.future);
      yield* store.watchActive(type).map(orderForDisplay);
    });

class CategoryActions {
  CategoryActions(this._uow, this._store, this._newId);

  final UnitOfWork _uow;
  final CategoryStore _store;
  final String Function() _newId;

  /// AC-13.3, AC-13.7, I-12, D11: one UnitOfWork.run — activeNames(type), validateNewCategory, then create when valid; nothing written when invalid.
  Future<NewCategoryValidation> create({
    required String name,
    required CategoryType type,
    required Iterable<String> reservedNames,
  }) {
    return _uow.run(() async {
      final taken = await _store.activeNames(type);
      final result = validateNewCategory(
        name: name,
        type: type,
        takenNames: taken,
        reservedNames: reservedNames,
      );
      if (result case ValidNewCategory(:final name)) {
        await _store.create(
          Category(id: _newId(), name: name, type: type, isDefault: false),
        );
      }
      return result;
    });
  }

  /// AC-13.4, AC-13.5, D9: UnitOfWork.run(store.deleteCustom(id)); typed result as is.
  Future<DeleteCategoryResult> delete(String id) {
    return _uow.run(() => _store.deleteCustom(id));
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
