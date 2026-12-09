import 'dart:async';

import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/core/providers/session_providers.dart';
import 'package:fin_track_ai/domain/categories/category.dart';
import 'package:fin_track_ai/domain/categories/category_store.dart';
import 'package:fin_track_ai/domain/categories/default_categories.dart';
import 'package:fin_track_ai/domain/categories/delete_category_result.dart';
import 'package:fin_track_ai/domain/persistence/unit_of_work.dart';
import 'package:fin_track_ai/features/categories/presentation/screens/categories_screen.dart';
import 'package:fin_track_ai/features/categories/presentation/widgets/add_category_sheet.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class PassThroughUnitOfWork implements UnitOfWork {
  @override
  Future<T> run<T>(Future<T> Function() action) => action();
}

class FakeCategoryStore implements CategoryStore {
  final rows = <Category>[...defaultCategories];
  final created = <Category>[];
  final deletedIds = <String>[];
  final _changes = StreamController<void>.broadcast();

  List<Category> active(CategoryType type) =>
      rows.where((c) => c.type == type && !deletedIds.contains(c.id)).toList();

  @override
  Future<void> ensureDefaults(Iterable<Category> defaults) async {}

  @override
  Future<void> create(Category category) async {
    rows.add(category);
    created.add(category);
    _changes.add(null);
  }

  @override
  Stream<List<Category>> watchActive(CategoryType type) async* {
    yield active(type);
    await for (final _ in _changes.stream) {
      yield active(type);
    }
  }

  @override
  Future<List<String>> activeNames(CategoryType type) async {
    return active(type).map((c) => c.name.value).toList();
  }

  @override
  Future<DeleteCategoryResult> deleteCustom(String id) async {
    final index = rows.indexWhere(
      (c) => c.id == id && !deletedIds.contains(c.id),
    );
    if (index == -1) {
      return const DeleteCategoryRejected(DeleteCategoryError.notFound);
    }
    final category = rows[index];
    if (category.isDefault) {
      return const DeleteCategoryRejected(DeleteCategoryError.isDefault);
    }
    rows.removeAt(index);
    deletedIds.add(id);
    _changes.add(null);
    return const CategoryDeleted();
  }
}

Category custom(
  String id,
  String name, [
  CategoryType type = CategoryType.expense,
]) {
  final parsed = CategoryName.parse(name);
  final categoryName = switch (parsed) {
    ValidCategoryName(:final value) => value,
    _ => throw ArgumentError('Invalid name: $name'),
  };
  return Category(id: id, name: categoryName, type: type, isDefault: false);
}

Widget app({
  required FakeCategoryStore store,
  Locale locale = const Locale('en'),
  Future<void> Function()? ensure,
}) {
  return ProviderScope(
    overrides: [
      categoryStoreProvider.overrideWith((ref) async => store),
      unitOfWorkProvider.overrideWith((ref) async => PassThroughUnitOfWork()),
      ensureDefaultCategoriesProvider.overrideWith(
        (ref) => (ensure ?? () async {})(),
      ),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      home: const CategoriesScreen(),
    ),
  );
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ar = lookupAppLocalizations(const Locale('ar'));

  testWidgets(
    'AC-13.1 D7 #65: en lists the defaults per tab in display order',
    (tester) async {
      final store = FakeCategoryStore();
      await tester.pumpWidget(app(store: store));
      await tester.pumpAndSettle();

      expect(find.text(en.expense), findsOneWidget);
      expect(find.text(en.income), findsOneWidget);

      final foodDy = tester.getTopLeft(find.text(en.categoryDefaultFood)).dy;
      final transportDy = tester
          .getTopLeft(find.text(en.categoryDefaultTransport))
          .dy;
      final shoppingDy = tester
          .getTopLeft(find.text(en.categoryDefaultShopping))
          .dy;
      final entertainmentDy = tester
          .getTopLeft(find.text(en.categoryDefaultEntertainment))
          .dy;
      final feesDy = tester.getTopLeft(find.text(en.categoryDefaultFees)).dy;
      final otherExpenseDy = tester
          .getTopLeft(find.text(en.categoryDefaultOtherExpense))
          .dy;

      expect(foodDy < transportDy, isTrue);
      expect(transportDy < shoppingDy, isTrue);
      expect(shoppingDy < entertainmentDy, isTrue);
      expect(entertainmentDy < feesDy, isTrue);
      expect(feesDy < otherExpenseDy, isTrue);

      await tester.tap(find.text(en.income));
      await tester.pumpAndSettle();

      final salaryDy = tester
          .getTopLeft(find.text(en.categoryDefaultSalary))
          .dy;
      final otherIncomeDy = tester
          .getTopLeft(find.text(en.categoryDefaultOtherIncome))
          .dy;

      expect(salaryDy < otherIncomeDy, isTrue);
    },
  );

  testWidgets('AC-13.1 #66: ar shows the Arabic default names', (tester) async {
    final store = FakeCategoryStore();
    await tester.pumpWidget(app(store: store, locale: const Locale('ar')));
    await tester.pumpAndSettle();

    expect(find.text(ar.categoryDefaultFood), findsOneWidget);
    expect(find.text(ar.categoryDefaultTransport), findsOneWidget);
    expect(find.text(ar.categoryDefaultShopping), findsOneWidget);
    expect(find.text(ar.categoryDefaultEntertainment), findsOneWidget);
    expect(find.text(ar.categoryDefaultFees), findsOneWidget);
    expect(find.text(ar.categoryDefaultOtherExpense), findsOneWidget);
  });

  testWidgets('AC-13.5 #67: only custom rows offer delete', (tester) async {
    final store = FakeCategoryStore();
    store.rows.add(custom('c1', 'Coffee'));

    await tester.pumpWidget(app(store: store));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('category-delete-c1')), findsOneWidget);

    for (final category in defaultCategories.where(
      (c) => c.type == CategoryType.expense,
    )) {
      expect(
        find.byKey(ValueKey('category-delete-${category.id}')),
        findsNothing,
      );
    }
  });

  testWidgets(
    'AC-13.4 #68: delete asks for confirmation; cancel keeps, delete removes',
    (tester) async {
      final store = FakeCategoryStore();
      store.rows.add(custom('c1', 'Coffee'));

      await tester.pumpWidget(app(store: store));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('category-delete-c1')));
      await tester.pumpAndSettle();

      expect(find.text(en.deleteCategoryTitle), findsOneWidget);
      expect(find.text(en.deleteCategoryBody), findsOneWidget);

      await tester.tap(find.text(en.cancel));
      await tester.pumpAndSettle();

      expect(find.text('Coffee'), findsOneWidget);
      expect(store.deletedIds, isEmpty);

      await tester.tap(find.byKey(const ValueKey('category-delete-c1')));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(en.delete),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Coffee'), findsNothing);
      expect(store.deletedIds, equals(['c1']));
    },
  );

  testWidgets(
    'AC-13.3 #69: a duplicate name shows the field error and keeps the sheet open',
    (tester) async {
      final store = FakeCategoryStore();
      store.rows.add(custom('c1', 'Coffee'));

      await tester.pumpWidget(app(store: store));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), ' coffee ');
      await tester.tap(find.text(en.createCategory));
      await tester.pumpAndSettle();

      expect(find.text(en.categoryNameExists), findsOneWidget);
      expect(find.byType(AddCategorySheet), findsOneWidget);
      expect(store.created, isEmpty);
    },
  );

  testWidgets(
    'AC-13.7 #70: empty and over-50 names show field errors; a valid name closes the sheet and lists it',
    (tester) async {
      final store = FakeCategoryStore();

      await tester.pumpWidget(app(store: store));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text(en.createCategory));
      await tester.pumpAndSettle();
      expect(find.text(en.categoryNameRequired), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'a' * 51);
      await tester.tap(find.text(en.createCategory));
      await tester.pumpAndSettle();
      expect(find.text(en.categoryNameTooLong), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Tea');
      await tester.tap(find.text(en.createCategory));
      await tester.pumpAndSettle();

      expect(find.byType(AddCategorySheet), findsNothing);
      expect(find.text('Tea'), findsOneWidget);
      expect(store.created.single.type, CategoryType.expense);
    },
  );

  testWidgets('D8 #71: the sheet creates a category of the current tab', (
    tester,
  ) async {
    final store = FakeCategoryStore();

    await tester.pumpWidget(app(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text(en.income));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Bonus');
    await tester.tap(find.text(en.createCategory));
    await tester.pumpAndSettle();

    expect(store.created.single.type, CategoryType.income);
    expect(find.text('Bonus'), findsOneWidget);
  });

  testWidgets(
    'D10 #72: a seeding failure shows MSG-16 with a retry that runs seeding again',
    (tester) async {
      final store = FakeCategoryStore();
      var calls = 0;

      await tester.pumpWidget(
        app(
          store: store,
          ensure: () async {
            calls++;
            throw StateError('seed');
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(en.unknownError), findsOneWidget);
      expect(find.text(en.retry), findsOneWidget);
      expect(calls, equals(1));

      await tester.tap(find.text(en.retry));
      await tester.pumpAndSettle();

      expect(calls, equals(2));
    },
  );
}
