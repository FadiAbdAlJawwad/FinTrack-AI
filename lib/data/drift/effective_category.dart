import 'package:drift/drift.dart';

import '../../domain/categories/category.dart';
import '../../domain/categories/default_categories.dart';
import 'app_database.dart';

final otherExpenseId = defaultCategories
    .firstWhere((c) => c.systemKey == SystemKey.otherExpense)
    .id;

final otherIncomeId = defaultCategories
    .firstWhere((c) => c.systemKey == SystemKey.otherIncome)
    .id;

final _cache = Expando<Expression<String>>();

/// ADR-0013, I-22: the only place that resolves a transaction's category.
/// Every transaction read (lists, balances, reports, budgets, export) joins with
/// [effectiveCategoryJoin] and reads [effectiveCategoryId]; never transactions.category_id directly.
Join<HasResultSet, dynamic> effectiveCategoryJoin(AppDatabase db) =>
    leftOuterJoin(
      db.categories,
      db.categories.id.equalsExp(db.transactions.categoryId),
    );

/// income/expense whose category row is missing or deleted → 'sys-other-income' / 'sys-other-expense' by kind;
/// otherwise transactions.category_id (transfers keep NULL).
Expression<String> effectiveCategoryId(AppDatabase db) {
  final cached = _cache[db];
  if (cached != null) return cached;

  final orphan =
      db.transactions.kind.isIn(const ['income', 'expense']) &
      (db.categories.id.isNull() | db.categories.deleted.equals(true));

  final expression = CaseWhenExpression<String>(
    cases: [
      CaseWhen(
        orphan & db.transactions.kind.equals('expense'),
        then: Constant(otherExpenseId),
      ),
      CaseWhen(
        orphan & db.transactions.kind.equals('income'),
        then: Constant(otherIncomeId),
      ),
    ],
    orElse: db.transactions.categoryId,
  );

  _cache[db] = expression;
  return expression;
}
