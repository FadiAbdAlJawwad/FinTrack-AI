import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/categories_writer.dart';
import 'package:fin_track_ai/data/drift/database_factory.dart';
import 'package:fin_track_ai/data/drift/drift_category_store.dart';
import 'package:fin_track_ai/data/drift/drift_unit_of_work.dart';
import 'package:fin_track_ai/data/drift/effective_category.dart';
import 'package:fin_track_ai/domain/categories/default_categories.dart';
import 'package:fin_track_ai/domain/categories/delete_category_result.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> seedCategory(
  AppDatabase db, {
  required String id,
  required String name,
  required String type,
  bool isDefault = false,
  String? systemKey,
  bool deleted = false,
}) async {
  await db
      .into(db.categories)
      .insert(
        CategoriesCompanion.insert(
          id: id,
          name: name,
          type: type,
          isDefault: isDefault,
          systemKey: Value(systemKey),
          deleted: Value(deleted),
        ),
      );
}

Future<void> seedTransaction(
  AppDatabase db, {
  required String id,
  required String kind,
  String? categoryId,
}) async {
  await db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: id,
          kind: kind,
          date: LocalDate(2026, 12, 1),
          walletId: const Value('w1'),
          categoryId: Value(categoryId),
          amountMinor: const Value(1000),
          currency: const Value('ILS'),
        ),
      );
}

Future<void> seedBudget(
  AppDatabase db, {
  required String id,
  required String categoryId,
  bool deleted = false,
}) async {
  await db
      .into(db.budgets)
      .insert(
        BudgetsCompanion.insert(
          id: id,
          categoryId: categoryId,
          limitMinor: 5000,
          currency: 'ILS',
          effectiveFrom: '2026-12-01',
          deleted: Value(deleted),
        ),
      );
}

Future<Map<String, String?>> effective(AppDatabase db) async {
  final query = db.select(db.transactions).join([effectiveCategoryJoin(db)])
    ..addColumns([effectiveCategoryId(db)]);
  final rows = await query.get();
  return {
    for (final row in rows)
      row.readTable(db.transactions).id: row.read(effectiveCategoryId(db)),
  };
}

void main() {
  late AppDatabase db;
  late DriftUnitOfWork uow;
  late CategoriesWriter writer;
  late DriftCategoryStore store;

  setUp(() {
    db = openInMemory();
    uow = DriftUnitOfWork(db);
    writer = CategoriesWriter(db, DateTime.now);
    store = DriftCategoryStore(db, writer);
  });

  tearDown(() async {
    await db.close();
  });

  test('AC-13.4 #23: deleting a custom category tombstones it and its live budgets in one outbox row', () async {
    await seedCategory(db, id: 'c1', name: 'Custom 1', type: 'expense');
    await seedCategory(db, id: 'c2', name: 'Custom 2', type: 'expense');
    await seedBudget(db, id: 'b1', categoryId: 'c1');
    await seedBudget(db, id: 'b2', categoryId: 'c1', deleted: true);
    await seedBudget(db, id: 'b3', categoryId: 'c2');
    await seedTransaction(db, id: 't1', kind: 'expense', categoryId: 'c1');
    await seedTransaction(db, id: 't2', kind: 'expense', categoryId: 'c1');

    final snapshot = await db.select(db.transactions).get();

    final result = await uow.run(() => store.deleteCustom('c1'));
    expect(result, equals(const CategoryDeleted()));

    final c1 = await (db.select(
      db.categories,
    )..where((c) => c.id.equals('c1'))).getSingle();
    expect(c1.deleted, isTrue);

    final b1 = await (db.select(
      db.budgets,
    )..where((b) => b.id.equals('b1'))).getSingle();
    expect(b1.deleted, isTrue);

    final b3 = await (db.select(
      db.budgets,
    )..where((b) => b.id.equals('b3'))).getSingle();
    expect(b3.deleted, isFalse);

    final outbox = await db.select(db.outbox).get();
    expect(outbox, hasLength(1));

    final writes = jsonDecode(outbox.first.writes) as List<dynamic>;
    expect(
      writes,
      equals([
        {
          'collection': 'categories',
          'docId': 'c1',
          'op': 'update',
          'data': {'deleted': true},
        },
        {
          'collection': 'budgets',
          'docId': 'b1',
          'op': 'update',
          'data': {'deleted': true},
        },
      ]),
    );

    final keys = jsonDecode(outbox.first.keys) as List<dynamic>;
    expect(keys, equals(['categories/c1', 'budgets/b1']));

    final currentTransactions = await db.select(db.transactions).get();
    expect(currentTransactions, equals(snapshot));
  });

  test('AC-13.5 #24: a default or system category is never deleted', () async {
    await uow.run(() => store.ensureDefaults(defaultCategories));

    final outboxBefore = await db.select(db.outbox).get();
    final n = outboxBefore.length;

    final res1 = await uow.run(() => store.deleteCustom('sys-fees'));
    expect(
      res1,
      equals(const DeleteCategoryRejected(DeleteCategoryError.isDefault)),
    );

    final res2 = await uow.run(() => store.deleteCustom('def-food'));
    expect(
      res2,
      equals(const DeleteCategoryRejected(DeleteCategoryError.isDefault)),
    );

    final sysFees = await (db.select(
      db.categories,
    )..where((c) => c.id.equals('sys-fees'))).getSingle();
    expect(sysFees.deleted, isFalse);

    final defFood = await (db.select(
      db.categories,
    )..where((c) => c.id.equals('def-food'))).getSingle();
    expect(defFood.deleted, isFalse);

    final outboxAfter = await db.select(db.outbox).get();
    expect(outboxAfter, hasLength(n));
  });

  test('AC-13.4 #25: a missing or already deleted category is notFound and nothing is written', () async {
    await seedCategory(
      db,
      id: 'c9',
      name: 'Custom 9',
      type: 'expense',
      deleted: true,
    );

    final res1 = await uow.run(() => store.deleteCustom('nope'));
    expect(
      res1,
      equals(const DeleteCategoryRejected(DeleteCategoryError.notFound)),
    );

    final res2 = await uow.run(() => store.deleteCustom('c9'));
    expect(
      res2,
      equals(const DeleteCategoryRejected(DeleteCategoryError.notFound)),
    );

    final outbox = await db.select(db.outbox).get();
    expect(outbox, isEmpty);
  });

  test('ADR-0010/5 #26: deleteCustom outside run throws StateError and writes nothing', () async {
    await seedCategory(db, id: 'c1', name: 'Custom 1', type: 'expense');

    await expectLater(
      () => store.deleteCustom('c1'),
      throwsA(isA<StateError>()),
    );

    final c1 = await (db.select(
      db.categories,
    )..where((c) => c.id.equals('c1'))).getSingle();
    expect(c1.deleted, isFalse);

    final outbox = await db.select(db.outbox).get();
    expect(outbox, isEmpty);
  });

  test('AC-13.6 #27: an expense recorded in the category after its delete reads as Other', () async {
    await seedCategory(db, id: 'c1', name: 'Custom 1', type: 'expense');
    await uow.run(() => store.deleteCustom('c1'));

    await seedTransaction(db, id: 't9', kind: 'expense', categoryId: 'c1');

    final map = await effective(db);
    expect(map['t9'], equals('sys-other-expense'));
  });
}
