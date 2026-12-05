import 'package:fin_track_ai/core/providers/clock_provider.dart';
import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/data/drift/database_factory.dart';
import 'package:fin_track_ai/data/drift/drift_unit_of_work.dart';
import 'package:fin_track_ai/data/drift/drift_wallet_store.dart';
import 'package:fin_track_ai/data/drift/wallets_writer.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/wallets/wallet.dart';
import 'package:fin_track_ai/features/auth/domain/models/user_model.dart';
import 'package:fin_track_ai/features/auth/presentation/state/auth_controller.dart';
import 'package:fin_track_ai/features/currency/data/repositories/firestore_currency_repository.dart';
import 'package:fin_track_ai/features/currency/data/services/exchange_rate_service.dart';
import 'package:fin_track_ai/features/currency/domain/repositories/currency_repository.dart';
import 'package:fin_track_ai/features/currency/presentation/state/currency_controller.dart';
import 'package:fin_track_ai/features/dashboard/presentation/state/dashboard_controller.dart';
import 'package:fin_track_ai/features/transactions/data/repositories/firestore_transaction_repository.dart';
import 'package:fin_track_ai/features/transactions/domain/models/transaction_model.dart';
import 'package:fin_track_ai/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/transaction_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class FixedTxRepository extends Fake implements TransactionRepository {
  FixedTxRepository(this.transactions);

  final List<TransactionModel> transactions;

  @override
  Stream<List<TransactionModel>> getTransactionsStream() =>
      Stream.value(transactions);
}

class FixedCurrencyRepository extends Fake implements CurrencyRepository {
  FixedCurrencyRepository(this.base);

  final String base;

  @override
  Stream<String> watchBaseCurrency() => Stream.value(base);
}

class FakeRateService extends Fake implements ExchangeRateService {
  @override
  Future<void> ensureLoaded() async {}

  @override
  double rateBetween(String from, String to) => 1.0;
}

void main() {
  test('AC-03.4: wallet with opening 500 ILS and no transactions → dashboardControllerProvider incomeMinor == 0', () async {
    final db = openInMemory();
    addTearDown(db.close);

    final uow = DriftUnitOfWork(db);
    final store = DriftWalletStore(db, WalletsWriter(db, DateTime.now));
    final wallet = Wallet(
      id: 'w1',
      name: (WalletName.parse('ILS Wallet') as ValidWalletName).value,
      kind: WalletKind.cash,
      openingBalance: const Money(50000, CurrencyCode.ils),
      status: WalletStatus.active,
      createdOn: LocalDate(2026, 1, 1),
      hasTransactions: false,
    );

    await uow.run(() async {
      await store.create(wallet);
    });

    final emittedWallets = await store.watchActive().first;
    expect(emittedWallets, hasLength(1));

    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) async => db),
        transactionRepositoryProvider.overrideWithValue(FixedTxRepository([])),
        currencyRepositoryProvider.overrideWithValue(
          FixedCurrencyRepository('ILS'),
        ),
        exchangeRateServiceProvider.overrideWithValue(FakeRateService()),
        clockProvider.overrideWithValue(() => DateTime(2024, 5, 20)),
        currentUserProvider.overrideWithValue(
          const UserModel(uid: 'u', email: '', fullName: ''),
        ),
      ],
    );
    addTearDown(container.dispose);

    container.listen(dashboardControllerProvider, (_, _) {});
    await container.read(exchangeRatesBootstrapProvider.future);
    await container.read(currencyControllerProvider.future);
    await container.read(transactionControllerProvider.future);

    final dashboardState = container
        .read(dashboardControllerProvider)
        .requireValue;
    expect(dashboardState.incomeMinor, 0);
  });
}
