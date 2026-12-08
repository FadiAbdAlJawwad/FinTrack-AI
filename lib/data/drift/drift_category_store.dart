import 'package:drift/drift.dart';

import '../../domain/categories/category.dart';
import '../../domain/categories/category_store.dart';
import '../../domain/categories/delete_category_result.dart';
import 'app_database.dart';
import 'categories_writer.dart';
import 'corrupt_stored_value_exception.dart';
import 'drift_unit_of_work.dart';

/// Reading a row whose type, systemKey or name does not parse throws
/// CorruptStoredValueException (same as DriftWalletStore).
class DriftCategoryStore implements CategoryStore {
  DriftCategoryStore(this._db, this._writer);

  final AppDatabase _db;
  final CategoriesWriter _writer;

  @override
  Future<void> ensureDefaults(Iterable<Category> defaults) async {
    await _writer.insertMissing(defaults.map(_toDto).toList());
  }

  @override
  Future<void> create(Category category) {
    return _writer.create(_toDto(category));
  }

  @override
  Stream<List<Category>> watchActive(CategoryType type) {
    return (_db.select(_db.categories)
          ..where((c) => c.type.equals(type.name) & c.deleted.equals(false)))
        .watch()
        .map((rows) => rows.map(_toDomain).toList());
  }

  @override
  Future<List<String>> activeNames(CategoryType type) {
    return (_db.select(_db.categories)
          ..where((c) => c.type.equals(type.name) & c.deleted.equals(false)))
        .map((row) => row.name)
        .get();
  }

  @override
  Future<DeleteCategoryResult> deleteCustom(String id) async {
    assertInUnitOfWork();
    final row = await (_db.select(
      _db.categories,
    )..where((c) => c.id.equals(id))).getSingleOrNull();

    if (row == null || row.deleted) {
      return const DeleteCategoryRejected(DeleteCategoryError.notFound);
    }
    if (row.isDefault) {
      return const DeleteCategoryRejected(DeleteCategoryError.isDefault);
    }

    await _writer.tombstoneWithBudgets(id);
    return const CategoryDeleted();
  }

  CategoryDto _toDto(Category c) {
    return CategoryDto(
      id: c.id,
      name: c.name.value,
      type: c.type.name,
      isDefault: c.isDefault,
      systemKey: c.systemKey?.name,
      deleted: false,
    );
  }

  Category _toDomain(CategoryDto row) {
    final type = CategoryType.values.asNameMap()[row.type];
    if (type == null) {
      throw CorruptStoredValueException('categories', 'type', row.type);
    }

    final SystemKey? systemKey;
    if (row.systemKey == null) {
      systemKey = null;
    } else {
      systemKey = SystemKey.values.asNameMap()[row.systemKey];
      if (systemKey == null) {
        throw CorruptStoredValueException(
          'categories',
          'system_key',
          row.systemKey!,
        );
      }
    }

    final nameResult = CategoryName.parse(row.name);
    if (nameResult is! ValidCategoryName) {
      throw CorruptStoredValueException('categories', 'name', row.name);
    }

    return Category(
      id: row.id,
      name: nameResult.value,
      type: type,
      isDefault: row.isDefault,
      systemKey: systemKey,
    );
  }
}
