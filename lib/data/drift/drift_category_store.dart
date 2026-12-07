// ignore_for_file: unused_field

import '../../domain/categories/category.dart';
import '../../domain/categories/category_store.dart';
import 'app_database.dart';
import 'categories_writer.dart';

/// Reading a row whose type, systemKey or name does not parse throws
/// CorruptStoredValueException (same as DriftWalletStore).
class DriftCategoryStore implements CategoryStore {
  DriftCategoryStore(this._db, this._writer);

  final AppDatabase _db;
  final CategoriesWriter _writer;

  @override
  Future<void> ensureDefaults(Iterable<Category> defaults) =>
      throw UnimplementedError('C2b');

  @override
  Future<void> create(Category category) => throw UnimplementedError('C2b');

  @override
  Stream<List<Category>> watchActive(CategoryType type) =>
      throw UnimplementedError('C2b');

  @override
  Future<List<String>> activeNames(CategoryType type) =>
      throw UnimplementedError('C2b');
}
