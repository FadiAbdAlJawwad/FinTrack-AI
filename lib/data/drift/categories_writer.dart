import 'dart:convert';

import 'package:drift/drift.dart';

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
  Future<List<String>> insertMissing(List<CategoryDto> categories) async {
    assertInUnitOfWork();
    if (categories.isEmpty) {
      return const [];
    }

    final inputIds = categories.map((c) => c.id).toList();
    final existingRows = await (_db.select(
      _db.categories,
    )..where((c) => c.id.isIn(inputIds))).get();
    final existingIds = existingRows.map((r) => r.id).toSet();

    final missing = categories
        .where((c) => !existingIds.contains(c.id))
        .toList();
    if (missing.isEmpty) {
      return const [];
    }

    for (final dto in missing) {
      await _db.into(_db.categories).insert(dto);
    }

    await _writeOutbox(missing);

    return missing.map((c) => c.id).toList();
  }

  /// ADR-0010/5. Plain insert (an existing id throws, never overwrites) + one outbox row with one `set` write.
  Future<void> create(CategoryDto category) async {
    assertInUnitOfWork();
    await _db.into(_db.categories).insert(category);
    await _writeOutbox([category]);
  }

  /// AC-13.4, I-26, ADR-0013, P-6. ADR-0010/5: inside UnitOfWork.run only.
  /// Sets deleted = true on category [id] and on each of its non-deleted budgets;
  /// one outbox row: first {'collection': 'categories', 'docId': id, 'op': 'update', 'data': {'deleted': true}},
  /// then one {'collection': 'budgets', 'docId': `<budget id>`, 'op': 'update', 'data': {'deleted': true}} per budget;
  /// keys 'categories/`<id>`' then 'budgets/`<budget id>`' in the same order. Never touches transactions.
  /// The caller checks the category exists, is not deleted and is not default.
  Future<void> tombstoneWithBudgets(String id) async {
    assertInUnitOfWork();
    final budgetRows =
        await (_db.select(_db.budgets)
              ..where((b) => b.categoryId.equals(id) & b.deleted.equals(false))
              ..orderBy([(b) => OrderingTerm.asc(b.id)]))
            .get();
    final budgetIds = budgetRows.map((b) => b.id).toList();

    await (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
      const CategoriesCompanion(deleted: Value(true)),
    );

    if (budgetIds.isNotEmpty) {
      await (_db.update(_db.budgets)..where((b) => b.id.isIn(budgetIds))).write(
        const BudgetsCompanion(deleted: Value(true)),
      );
    }

    final writes = <Map<String, dynamic>>[
      {
        'collection': 'categories',
        'docId': id,
        'op': 'update',
        'data': {'deleted': true},
      },
      for (final bId in budgetIds)
        {
          'collection': 'budgets',
          'docId': bId,
          'op': 'update',
          'data': {'deleted': true},
        },
    ];

    final keys = <String>[
      'categories/$id',
      for (final bId in budgetIds) 'budgets/$bId',
    ];

    await _insertOutboxRow(writes, keys);
  }

  Map<String, dynamic> _setData(CategoryDto c) {
    return {
      'name': c.name,
      'type': c.type,
      'isDefault': c.isDefault,
      if (c.systemKey != null) 'systemKey': c.systemKey,
      'deleted': c.deleted,
    };
  }

  Future<void> _writeOutbox(List<CategoryDto> dtos) async {
    final writes = dtos
        .map(
          (dto) => {
            'collection': 'categories',
            'docId': dto.id,
            'op': 'set',
            'data': _setData(dto),
          },
        )
        .toList();

    final keys = dtos.map((dto) => 'categories/${dto.id}').toList();

    await _insertOutboxRow(writes, keys);
  }

  Future<void> _insertOutboxRow(
    List<Map<String, dynamic>> writes,
    List<String> keys,
  ) async {
    await _db
        .into(_db.outbox)
        .insert(
          OutboxCompanion.insert(
            writes: jsonEncode(writes),
            keys: jsonEncode(keys),
            createdAt: _utcNow().millisecondsSinceEpoch,
          ),
        );
  }
}
