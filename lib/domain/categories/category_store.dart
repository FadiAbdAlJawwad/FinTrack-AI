import 'category.dart';

/// Persistence port for categories. Writes run only inside `UnitOfWork.run` (ADR-0010 rule 5).
abstract interface class CategoryStore {
  /// AC-13.1, P-3, MSE 29 Q3: inserts each of [defaults] whose id is absent
  /// (a deleted row counts as present); one outbox row for the inserted rows
  /// only; no outbox row when none is inserted.
  Future<void> ensureDefaults(Iterable<Category> defaults);

  /// Inserts one category and its outbox row. Does not check I-12: the caller
  /// validates with validateNewCategory first.
  Future<void> create(Category category);

  /// I-10, AC-13.2: non-deleted categories of [type]; order not defined.
  Stream<List<Category>> watchActive(CategoryType type);

  /// I-12, AC-13.3: stored names of non-deleted categories of [type]
  /// (default rows hold their key, P-9).
  Future<List<String>> activeNames(CategoryType type);
}
