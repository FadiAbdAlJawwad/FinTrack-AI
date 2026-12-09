import 'dart:async';

import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/database_factory.dart';
import 'package:fin_track_ai/domain/categories/category.dart';
import 'package:fin_track_ai/domain/categories/category_rules.dart';
import 'package:fin_track_ai/domain/categories/default_categories.dart';
import 'package:fin_track_ai/domain/categories/delete_category_result.dart';
import 'package:fin_track_ai/features/categories/presentation/state/categories_providers.dart';
import 'package:fin_track_ai/features/categories/presentation/utils/category_texts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = openInMemory();
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWith((ref) async => db)],
    );
    final uow = await container.read(unitOfWorkProvider.future);
    final store = await container.read(categoryStoreProvider.future);
    await uow.run(() => store.ensureDefaults(defaultCategories));
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<List<Category>> listOf(
    ProviderContainer c,
    CategoryType type, {
    bool Function(List<Category>)? until,
  }) async {
    final completer = Completer<List<Category>>();
    final sub = c.listen<AsyncValue<List<Category>>>(categoriesProvider(type), (
      _,
      next,
    ) {
      if (completer.isCompleted) return;
      if (next.hasError) {
        completer.completeError(next.error!, next.stackTrace);
        return;
      }
      final v = next.valueOrNull;
      if (v != null && (until == null || until(v))) completer.complete(v);
    }, fireImmediately: true);
    try {
      return await completer.future.timeout(const Duration(seconds: 2));
    } finally {
      sub.close();
    }
  }

  Future<int> categoryRows() async =>
      (await db.select(db.categories).get()).length;

  Future<int> outboxRows() async => (await db.select(db.outbox).get()).length;

  Category custom(String id, String name) {
    final parseResult = CategoryName.parse(name);
    if (parseResult is! ValidCategoryName) {
      throw ArgumentError('Invalid name for test category: $name');
    }
    return Category(
      id: id,
      name: parseResult.value,
      type: CategoryType.expense,
      isDefault: false,
    );
  }

  group('Categories Providers', () {
    test('D7 #58: orderForDisplay puts defaults in the fixed order, then custom A→Z', () {
      final expenseDefaultsReversed = defaultCategories
          .where((c) => c.type == CategoryType.expense)
          .toList()
          .reversed;
      final input = [
        ...expenseDefaultsReversed,
        custom('c1', 'banana'),
        custom('c2', 'Apple'),
      ];

      final result = orderForDisplay(input);
      expect(
        result.map((c) => c.id).toList(),
        equals([
          'def-food',
          'def-transport',
          'def-shopping',
          'def-entertainment',
          'sys-fees',
          'sys-other-expense',
          'c2',
          'c1',
        ]),
      );
    });

    test('AC-13.1 D7 #59: categoriesProvider lists the seeded defaults per type in display order', () async {
      final expenses = await listOf(container, CategoryType.expense);
      expect(
        expenses.map((c) => c.id).toList(),
        equals([
          'def-food',
          'def-transport',
          'def-shopping',
          'def-entertainment',
          'sys-fees',
          'sys-other-expense',
        ]),
      );

      final incomes = await listOf(container, CategoryType.income);
      expect(
        incomes.map((c) => c.id).toList(),
        equals(['def-salary', 'sys-other-income']),
      );
    });

    test('AC-13.2 D11 #60: create writes one custom row and one outbox row, listed under its type only', () async {
      final actions = await container.read(categoryActionsProvider.future);
      final before = await outboxRows();

      final result = await actions.create(
        name: 'Coffee',
        type: CategoryType.expense,
        reservedNames: reservedCategoryNames(CategoryType.expense),
      );
      expect(result, isA<ValidNewCategory>());

      expect(await categoryRows(), 9);
      expect(await outboxRows(), before + 1);

      final expenseList = await listOf(
        container,
        CategoryType.expense,
        until: (list) => list.any((c) => c.name.value == 'Coffee'),
      );
      final newCategory = expenseList.firstWhere(
        (c) => c.name.value == 'Coffee',
      );
      expect(newCategory.isDefault, isFalse);
      expect(newCategory.id, matches(RegExp(r'^[A-Za-z0-9]{20}$')));
      expect(expenseList.last.name.value, 'Coffee');

      final incomeList = await listOf(container, CategoryType.income);
      expect(incomeList.any((c) => c.name.value == 'Coffee'), isFalse);
    });

    test(
      'AC-13.3 I-12 #61: duplicate names are rejected and nothing is written',
      () async {
        final actions = await container.read(categoryActionsProvider.future);

        final firstCreate = await actions.create(
          name: 'Coffee',
          type: CategoryType.expense,
          reservedNames: reservedCategoryNames(CategoryType.expense),
        );
        expect(firstCreate, isA<ValidNewCategory>());

        final outboxBefore = await outboxRows();

        final duplicateCustom = await actions.create(
          name: ' coffee ',
          type: CategoryType.expense,
          reservedNames: reservedCategoryNames(CategoryType.expense),
        );
        expect(
          duplicateCustom,
          const InvalidNewCategory(CategoryFieldError.duplicateName),
        );

        final duplicateReserved = await actions.create(
          name: 'طعام',
          type: CategoryType.expense,
          reservedNames: reservedCategoryNames(CategoryType.expense),
        );
        expect(
          duplicateReserved,
          const InvalidNewCategory(CategoryFieldError.duplicateName),
        );

        expect(await categoryRows(), 9);
        expect(await outboxRows(), outboxBefore);

        final salaryExpense = await actions.create(
          name: 'Salary',
          type: CategoryType.expense,
          reservedNames: reservedCategoryNames(CategoryType.expense),
        );
        expect(salaryExpense, isA<ValidNewCategory>());
        expect(await categoryRows(), 10);
      },
    );

    test('AC-13.7 #62: empty and over-50 names are rejected and nothing is written', () async {
      final actions = await container.read(categoryActionsProvider.future);

      final emptyResult = await actions.create(
        name: '   ',
        type: CategoryType.expense,
        reservedNames: reservedCategoryNames(CategoryType.expense),
      );
      expect(emptyResult, const InvalidNewCategory(CategoryFieldError.empty));

      final tooLongResult = await actions.create(
        name: 'a' * 51,
        type: CategoryType.expense,
        reservedNames: reservedCategoryNames(CategoryType.expense),
      );
      expect(
        tooLongResult,
        const InvalidNewCategory(CategoryFieldError.tooLong),
      );

      expect(await categoryRows(), 8);
      expect(await outboxRows(), 1);
    });

    test(
      'AC-13.4 #63: delete of a custom category removes it from the list',
      () async {
        final actions = await container.read(categoryActionsProvider.future);
        await actions.create(
          name: 'Coffee',
          type: CategoryType.expense,
          reservedNames: reservedCategoryNames(CategoryType.expense),
        );

        final expenseListBefore = await listOf(
          container,
          CategoryType.expense,
          until: (list) => list.any((c) => c.name.value == 'Coffee'),
        );
        final coffeeCategory = expenseListBefore.firstWhere(
          (c) => c.name.value == 'Coffee',
        );

        final deleteResult = await actions.delete(coffeeCategory.id);
        expect(deleteResult, const CategoryDeleted());

        await listOf(
          container,
          CategoryType.expense,
          until: (list) => !list.any((c) => c.name.value == 'Coffee'),
        );

        final row = await (db.select(
          db.categories,
        )..where((c) => c.id.equals(coffeeCategory.id))).getSingle();
        expect(row.deleted, isTrue);
      },
    );

    test('AC-13.5 #64: delete of a default category is rejected and writes nothing', () async {
      final actions = await container.read(categoryActionsProvider.future);
      final outboxBefore = await outboxRows();

      final deleteResult = await actions.delete('sys-fees');
      expect(
        deleteResult,
        const DeleteCategoryRejected(DeleteCategoryError.isDefault),
      );

      expect(await outboxRows(), outboxBefore);

      final expenses = await listOf(container, CategoryType.expense);
      expect(expenses.any((c) => c.id == 'sys-fees'), isTrue);
    });
  });
}
