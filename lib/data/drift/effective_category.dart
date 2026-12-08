import 'package:drift/drift.dart';

import 'app_database.dart';

/// ADR-0013, I-22: the only place that resolves a transaction's category.
/// Every transaction read (lists, balances, reports, budgets, export) joins with
/// [effectiveCategoryJoin] and reads [effectiveCategoryId]; never transactions.category_id directly.
Join<HasResultSet, dynamic> effectiveCategoryJoin(AppDatabase db) =>
    throw UnimplementedError('C3b');

/// income/expense whose category row is missing or deleted → 'sys-other-income' / 'sys-other-expense' by kind;
/// otherwise transactions.category_id (transfers keep NULL).
Expression<String> effectiveCategoryId(AppDatabase db) =>
    throw UnimplementedError('C3b');
