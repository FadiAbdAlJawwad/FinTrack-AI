import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/categories_writer.dart';
import 'package:fin_track_ai/data/drift/corrupt_stored_value_exception.dart';
import 'package:fin_track_ai/data/drift/database_factory.dart';
import 'package:fin_track_ai/data/drift/drift_category_store.dart';
import 'package:fin_track_ai/data/drift/drift_unit_of_work.dart';
import 'package:fin_track_ai/domain/categories/category.dart';
import 'package:fin_track_ai/domain/categories/default_categories.dart';
import 'package:flutter_test/flutter_test.dart';

Category cat(String id, String name, CategoryType type) {
  final nameResult = CategoryName.parse(name);
  if (nameResult is! ValidCategoryName) {
    throw ArgumentError('Invalid name for test category: $name');
  }
  return Category(
    id: id,
    name: nameResult.value,
    type: type,
    isDefault: false,
    systemKey: null,
  );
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

  test('AC-13.1 #15: ensureDefaults on an empty database inserts the 8 defaults and one outbox row', () async {
    await uow.run(() => store.ensureDefaults(defaultCategories));

    final categories = await db.select(db.categories).get();
    expect(categories, hasLength(8));

    expect(
      await store.watchActive(CategoryType.expense).first,
      unorderedEquals(
        defaultCategories.where((c) => c.type == CategoryType.expense),
      ),
    );
    expect(
      await store.watchActive(CategoryType.income).first,
      unorderedEquals(
        defaultCategories.where((c) => c.type == CategoryType.income),
      ),
    );

    final outbox = await db.select(db.outbox).get();
    expect(outbox, hasLength(1));

    final outboxRow = outbox.first;
    final writes = jsonDecode(outboxRow.writes) as List<dynamic>;
    expect(writes, hasLength(8));

    final docIds = writes.map((w) => w['docId']).toList();
    final expectedDocIds = defaultCategories.map((c) => c.id).toList();
    expect(docIds, equals(expectedDocIds));

    for (final write in writes) {
      expect(write['collection'], equals('categories'));
      expect(write['op'], equals('set'));
    }

    final keys = jsonDecode(outboxRow.keys) as List<dynamic>;
    final expectedKeys = defaultCategories
        .map((c) => 'categories/${c.id}')
        .toList();
    expect(keys, equals(expectedKeys));

    final sysFeesWrite = writes.firstWhere((w) => w['docId'] == 'sys-fees');
    expect(
      sysFeesWrite['data'],
      equals({
        'name': 'fees',
        'type': 'expense',
        'isDefault': true,
        'systemKey': 'fees',
        'deleted': false,
      }),
    );

    final defFoodWrite = writes.firstWhere((w) => w['docId'] == 'def-food');
    expect(
      defFoodWrite['data'],
      equals({
        'name': 'food',
        'type': 'expense',
        'isDefault': true,
        'deleted': false,
      }),
    );
  });

  test('MSE 29 Q3 #16: a second ensureDefaults writes nothing', () async {
    await uow.run(() => store.ensureDefaults(defaultCategories));
    await uow.run(() => store.ensureDefaults(defaultCategories));

    final categories = await db.select(db.categories).get();
    expect(categories, hasLength(8));

    final outbox = await db.select(db.outbox).get();
    expect(outbox, hasLength(1));
  });

  test('MSE 29 Q3 #17: only missing defaults are inserted and sent', () async {
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'sys-fees',
            name: 'fees',
            type: 'expense',
            isDefault: true,
            systemKey: const Value('fees'),
          ),
        );
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'sys-other-expense',
            name: 'otherExpense',
            type: 'expense',
            isDefault: true,
            systemKey: const Value('otherExpense'),
            deleted: const Value(true),
          ),
        );
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'sys-other-income',
            name: 'otherIncome',
            type: 'income',
            isDefault: true,
            systemKey: const Value('otherIncome'),
          ),
        );

    await uow.run(() => store.ensureDefaults(defaultCategories));

    final outbox = await db.select(db.outbox).get();
    expect(outbox, hasLength(1));

    final writes = jsonDecode(outbox.first.writes) as List<dynamic>;
    final docIds = writes.map((w) => w['docId']).toList();
    expect(
      docIds,
      equals([
        'def-food',
        'def-transport',
        'def-shopping',
        'def-entertainment',
        'def-salary',
      ]),
    );

    final sysOtherExpenseRow = await (db.select(
      db.categories,
    )..where((c) => c.id.equals('sys-other-expense'))).getSingle();
    expect(sysOtherExpenseRow.deleted, isTrue);
  });

  test(
    'AC-13.2 #18: watchActive returns non-deleted categories of the type only',
    () async {
      await db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: 'e1',
              name: 'Expense 1',
              type: 'expense',
              isDefault: false,
            ),
          );
      await db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: 'e2',
              name: 'Expense 2',
              type: 'expense',
              isDefault: false,
              deleted: const Value(true),
            ),
          );
      await db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: 'i1',
              name: 'Income 1',
              type: 'income',
              isDefault: false,
            ),
          );

      final expenses = await store.watchActive(CategoryType.expense).first;
      expect(
        expenses,
        unorderedEquals([cat('e1', 'Expense 1', CategoryType.expense)]),
      );

      final incomes = await store.watchActive(CategoryType.income).first;
      expect(
        incomes,
        unorderedEquals([cat('i1', 'Income 1', CategoryType.income)]),
      );
    },
  );

  test('AC-13.3 #19: activeNames lists non-deleted names of the type; a deleted name is free', () async {
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'c1',
            name: 'Coffee',
            type: 'expense',
            isDefault: false,
            deleted: const Value(true),
          ),
        );
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'c2',
            name: 'Tea',
            type: 'expense',
            isDefault: false,
          ),
        );
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'c3',
            name: 'Bonus',
            type: 'income',
            isDefault: false,
          ),
        );

    final names = await store.activeNames(CategoryType.expense);
    expect(names, unorderedEquals(['Tea']));
  });

  test(
    'AC-13.3 #20: create inside run writes the row and one set outbox row',
    () async {
      final category = cat('c1', 'Coffee', CategoryType.expense);
      await uow.run(() => store.create(category));

      final active = await store.watchActive(CategoryType.expense).first;
      expect(active, equals([category]));

      final outbox = await db.select(db.outbox).get();
      expect(outbox, hasLength(1));

      final writes = jsonDecode(outbox.first.writes) as List<dynamic>;
      expect(writes, hasLength(1));
      expect(
        writes.first,
        equals({
          'collection': 'categories',
          'docId': 'c1',
          'op': 'set',
          'data': {
            'name': 'Coffee',
            'type': 'expense',
            'isDefault': false,
            'deleted': false,
          },
        }),
      );

      final keys = jsonDecode(outbox.first.keys) as List<dynamic>;
      expect(keys, equals(['categories/c1']));
    },
  );

  test('ADR-0010/5 #21: create and ensureDefaults outside run throw StateError and write nothing', () async {
    final category = cat('c1', 'Coffee', CategoryType.expense);

    await expectLater(() => store.create(category), throwsA(isA<StateError>()));
    await expectLater(
      () => store.ensureDefaults(defaultCategories),
      throwsA(isA<StateError>()),
    );

    final categories = await db.select(db.categories).get();
    expect(categories, isEmpty);

    final outbox = await db.select(db.outbox).get();
    expect(outbox, isEmpty);
  });

  test(
    'AC-13.2 #22: watchActive fails on a stored name that does not parse',
    () async {
      await db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: 'c1',
              name: '   ',
              type: 'expense',
              isDefault: false,
            ),
          );

      await expectLater(
        store.watchActive(CategoryType.expense).first,
        throwsA(isA<CorruptStoredValueException>()),
      );
    },
  );
}
