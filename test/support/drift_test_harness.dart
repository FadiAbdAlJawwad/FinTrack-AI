import 'package:drift/drift.dart' hide isNull;
import 'package:fin_track_ai/core/providers/clock_provider.dart';
import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/database_factory.dart';
import 'package:fin_track_ai/domain/categories/category.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/clock.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/wallets/wallet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class FakeClock implements Clock {
  const FakeClock(this.today);

  final LocalDate today;

  @override
  LocalDate localToday() => today;
}

AppDatabase openTestDb() {
  final db = openInMemory();
  addTearDown(db.close);
  return db;
}

Future<void> seedWallet(
  AppDatabase db, {
  required String id,
  String currency = 'USD',
  int openingBalanceMinor = 10000,
  String status = 'active',
  bool hasTransactions = false,
  bool deleted = false,
}) async {
  await db
      .into(db.wallets)
      .insert(
        WalletsCompanion.insert(
          id: id,
          name: 'Wallet $id',
          kind: 'bank',
          currency: currency,
          openingBalanceMinor: openingBalanceMinor,
          status: status,
          createdOn: LocalDate(2026, 1, 1),
          hasTransactions: Value(hasTransactions),
          deleted: Value(deleted),
        ),
      );
}

Future<void> seedCategory(
  AppDatabase db, {
  required String id,
  required String type,
  bool isDefault = true,
  bool deleted = false,
}) async {
  await db
      .into(db.categories)
      .insert(
        CategoriesCompanion.insert(
          id: id,
          name: id,
          type: type,
          isDefault: isDefault,
          deleted: Value(deleted),
        ),
      );
}

Wallet walletOf({
  required String id,
  CurrencyCode currency = CurrencyCode.usd,
  int openingBalanceMinor = 10000,
  WalletStatus status = WalletStatus.active,
}) {
  final nameResult = WalletName.parse('Wallet $id') as ValidWalletName;
  return Wallet(
    id: id,
    name: nameResult.value,
    kind: WalletKind.bank,
    openingBalance: Money(openingBalanceMinor, currency),
    status: status,
    createdOn: LocalDate(2026, 1, 1),
    hasTransactions: false,
  );
}

Category categoryOf({required String id, required CategoryType type}) {
  final nameResult = CategoryName.parse(id) as ValidCategoryName;
  return Category(
    id: id,
    name: nameResult.value,
    type: type,
    isDefault: true,
    systemKey: null,
  );
}

ProviderContainer containerFor(AppDatabase db, {LocalDate? today}) {
  var txCounter = 0;
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWith((ref) async => db),
      domainClockProvider.overrideWithValue(
        FakeClock(today ?? LocalDate(2026, 12, 10)),
      ),
      transactionIdProvider.overrideWithValue(() {
        txCounter++;
        return 't-$txCounter';
      }),
    ],
  );
  addTearDown(container.dispose);
  return container;
}
