import 'package:fin_track_ai/domain/categories/category.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/sheet_options_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/drift_test_harness.dart';

void main() {
  test('I-13 I-10 #64: the sheet lists active wallets and live categories of one type', () async {
    final db = openTestDb();
    await seedWallet(db, id: 'w1', status: 'active');
    await seedWallet(db, id: 'w2', status: 'archived');
    await seedWallet(db, id: 'w3', deleted: true);
    await seedCategory(db, id: 'def-food', type: 'expense');
    await seedCategory(db, id: 'c-del', type: 'expense', deleted: true);
    await seedCategory(db, id: 'def-salary', type: 'income');

    final container = containerFor(db);
    container.listen(activeWalletsProvider, (_, _) {});
    container.listen(activeCategoriesProvider(CategoryType.expense), (_, _) {});
    container.listen(activeCategoriesProvider(CategoryType.income), (_, _) {});

    final wallets = await container.read(activeWalletsProvider.future);
    expect(wallets.map((w) => w.id), equals(['w1']));

    final expenseCategories = await container.read(
      activeCategoriesProvider(CategoryType.expense).future,
    );
    expect(expenseCategories.map((c) => c.id).toSet(), equals({'def-food'}));

    final incomeCategories = await container.read(
      activeCategoriesProvider(CategoryType.income).future,
    );
    expect(incomeCategories.map((c) => c.id), equals(['def-salary']));
  });
}
