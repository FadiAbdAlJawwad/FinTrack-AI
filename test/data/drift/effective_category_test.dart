import 'package:drift/drift.dart' hide isNull;
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/database_factory.dart';
import 'package:fin_track_ai/data/drift/effective_category.dart';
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

  setUp(() {
    db = openInMemory();
  });

  tearDown(() async {
    await db.close();
  });

  test('ADR-0013 #28: a deleted category reads as Other by kind', () async {
    await seedCategory(
      db,
      id: 'cE',
      name: 'Custom E',
      type: 'expense',
      deleted: true,
    );
    await seedCategory(
      db,
      id: 'cI',
      name: 'Custom I',
      type: 'income',
      deleted: true,
    );
    await seedTransaction(db, id: 'tE', kind: 'expense', categoryId: 'cE');
    await seedTransaction(db, id: 'tI', kind: 'income', categoryId: 'cI');

    final map = await effective(db);
    expect(map['tE'], equals('sys-other-expense'));
    expect(map['tI'], equals('sys-other-income'));
  });

  test(
    'ADR-0013 #29: a missing category reads as Other until its row arrives',
    () async {
      await seedTransaction(db, id: 'tM', kind: 'expense', categoryId: 'late');

      final mapBefore = await effective(db);
      expect(mapBefore['tM'], equals('sys-other-expense'));

      await seedCategory(
        db,
        id: 'late',
        name: 'Late Category',
        type: 'expense',
      );

      final mapAfter = await effective(db);
      expect(mapAfter['tM'], equals('late'));
    },
  );

  test('ADR-0013 #30: a transfer keeps a NULL category', () async {
    await seedTransaction(db, id: 'tX', kind: 'transfer');

    final map = await effective(db);
    expect(map['tX'], isNull);
  });

  test('I-15 #31: live categories, including Fees, are kept', () async {
    await seedCategory(
      db,
      id: 'sys-fees',
      name: 'fees',
      type: 'expense',
      isDefault: true,
      systemKey: 'fees',
    );
    await seedCategory(db, id: 'c1', name: 'Custom 1', type: 'expense');
    await seedTransaction(
      db,
      id: 'tF',
      kind: 'expense',
      categoryId: 'sys-fees',
    );
    await seedTransaction(db, id: 't1', kind: 'expense', categoryId: 'c1');

    final map = await effective(db);
    expect(map['tF'], equals('sys-fees'));
    expect(map['t1'], equals('c1'));
  });
}
