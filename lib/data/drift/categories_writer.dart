// ignore_for_file: unused_field, unused_import

import 'app_database.dart';
import 'drift_unit_of_work.dart';

/// `set` data = name, type, isDefault, deleted, and systemKey only when not null
/// (validCategory; serverUpdatedAt is stamped by sync).
class CategoriesWriter {
  CategoriesWriter(this._db, this._utcNow);

  final AppDatabase _db;
  final DateTime Function() _utcNow;

  /// ADR-0010/5: inside UnitOfWork.run only (assertInUnitOfWork first).
  /// Inserts each of [categories] whose id is absent (a deleted row counts as present),
  /// in input order. One outbox row holding one `set` write and one key
  /// `categories/<id>` per inserted row; no outbox row when none is inserted.
  /// Returns the inserted ids in input order.
  Future<List<String>> insertMissing(List<CategoryDto> categories) =>
      throw UnimplementedError('C2b');

  /// ADR-0010/5. Plain insert (an existing id throws, never overwrites) + one outbox row with one `set` write.
  Future<void> create(CategoryDto category) => throw UnimplementedError('C2b');
}
