import 'dart:async';

import 'package:drift/drift.dart' hide isNull;
import 'package:fin_track_ai/core/providers/clock_provider.dart';
import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/domain/categories/category.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/income_expense_validation.dart';
import 'package:fin_track_ai/domain/wallets/wallet.dart';
import 'package:fin_track_ai/features/currency/data/services/exchange_rate_service.dart';
import 'package:fin_track_ai/features/currency/domain/models/app_currency.dart';
import 'package:fin_track_ai/features/currency/presentation/state/currency_controller.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/record_transaction.dart';
import 'package:fin_track_ai/features/wallets/domain/models/wallets_overview.dart';
import 'package:fin_track_ai/features/wallets/presentation/state/wallets_overview_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../support/drift_test_harness.dart';

class _Rates extends Fake implements ExchangeRateService {
  _Rates(this.rates);
  final Map<(String, String), double> rates;

  @override
  Future<void> ensureLoaded() async {}

  @override
  double rateBetween(String from, String to) {
    if (from == to) return 1.0;
    final rate = rates[(from, to)];
    if (rate == null) throw Exception('no rate');
    return rate;
  }
}

class _Currency extends CurrencyController {
  _Currency(this.code);
  final String code;

  @override
  Stream<String> build() => Stream.value(code);
}

ProviderContainer _container(
  AppDatabase db, {
  Map<(String, String), double> rates = const {},
}) {
  var txCounter = 0;
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWith((ref) async => db),
      domainClockProvider.overrideWithValue(FakeClock(LocalDate(2026, 12, 10))),
      transactionIdProvider.overrideWithValue(() {
        txCounter++;
        return 't-$txCounter';
      }),
      currencyControllerProvider.overrideWith(() => _Currency('USD')),
      exchangeRateServiceProvider.overrideWithValue(_Rates(rates)),
      exchangeRatesBootstrapProvider.overrideWith((ref) => Future.value()),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<void> _rec(
  ProviderContainer c,
  IncomeExpenseType type,
  String amountText,
  Wallet wallet, {
  LocalDate? date,
  bool confirm = false,
}) async {
  final record = await c.read(recordTransactionProvider.future);
  final category = categoryOf(
    id: type == IncomeExpenseType.expense ? 'def-food' : 'def-salary',
    type: type == IncomeExpenseType.expense
        ? CategoryType.expense
        : CategoryType.income,
  );
  final result = await record(
    type: type,
    amountText: amountText,
    wallet: wallet,
    category: category,
    date: date ?? LocalDate(2026, 12, 1),
    overdraftConfirmed: confirm,
  );
  expect(result, isA<RecordSaved>());
}

Future<WalletsOverview> _overview(ProviderContainer c) async {
  c.listen(walletsOverviewProvider, (_, _) {});
  for (var i = 0; i < 20; i++) {
    final state = c.read(walletsOverviewProvider);
    if (state.hasValue) {
      return state.requireValue;
    }
    await Future<void>.delayed(Duration.zero);
  }
  final finalState = c.read(walletsOverviewProvider);
  if (finalState.hasValue) {
    return finalState.requireValue;
  }
  fail(
    'walletsOverviewProvider never had a value after 20 polls (state: $finalState)',
  );
}

void main() {
  late AppDatabase db;

  setUp(() async {
    db = openTestDb();
    await seedCategory(db, id: 'def-food', type: 'expense');
    await seedCategory(db, id: 'def-salary', type: 'income');
  });

  test('AC-10.1 R-01 #91: a wallet balance is opening plus income minus expense from Drift', () async {
    await seedWallet(db, id: 'w1', currency: 'USD', openingBalanceMinor: 10000);
    final c = _container(db);

    await _rec(c, IncomeExpenseType.income, '5', walletOf(id: 'w1'));
    await _rec(c, IncomeExpenseType.expense, '2', walletOf(id: 'w1'));

    final overview = await _overview(c);
    expect(overview.wallets.length, 1);
    final wb = overview.wallets.single;
    expect(wb.walletCurrencyBalanceMinor, 10300);
    expect(wb.balanceMinor, 10300);
    expect(overview.totalMinor, 10300);
    expect(overview.hasUnassigned, isFalse);
  });

  test(
    'AC-05.1 #92: a new transaction changes the balance without a network read',
    () async {
      await seedWallet(
        db,
        id: 'w1',
        currency: 'USD',
        openingBalanceMinor: 10000,
      );
      final c = _container(db);

      final o1 = await _overview(c);
      expect(o1.wallets.single.walletCurrencyBalanceMinor, 10000);

      await _rec(c, IncomeExpenseType.expense, '25.50', walletOf(id: 'w1'));

      WalletsOverview? o2;
      for (var i = 0; i < 20; i++) {
        final state = c.read(walletsOverviewProvider);
        if (state.hasValue &&
            state.requireValue.wallets.single.walletCurrencyBalanceMinor !=
                10000) {
          o2 = state.requireValue;
          break;
        }
        await Future<void>.delayed(Duration.zero);
      }
      if (o2 == null) {
        final state = c.read(walletsOverviewProvider);
        if (state.hasValue) {
          o2 = state.requireValue;
        } else {
          fail('walletsOverviewProvider never updated after transaction');
        }
      }
      expect(o2.wallets.single.walletCurrencyBalanceMinor, 7450);
    },
  );

  test('AC-05.6 #93: a confirmed overdraft shows a negative balance', () async {
    await seedWallet(db, id: 'w1', currency: 'USD', openingBalanceMinor: 1000);
    final c = _container(db);

    await _rec(
      c,
      IncomeExpenseType.expense,
      '15',
      walletOf(id: 'w1'),
      confirm: true,
    );

    final overview = await _overview(c);
    final wb = overview.wallets.single;
    expect(wb.walletCurrencyBalanceMinor, -500);
    expect(wb.balanceMinor, -500);
    expect(overview.totalMinor, -500);
  });

  test(
    'C2 #94: a JOD wallet keeps its own balance and converts the total',
    () async {
      await seedWallet(
        db,
        id: 'w1',
        currency: 'JOD',
        openingBalanceMinor: 100000,
      );
      final c = _container(db, rates: {('JOD', 'USD'): 2.0});

      await _rec(
        c,
        IncomeExpenseType.income,
        '1',
        walletOf(
          id: 'w1',
          currency: CurrencyCode.jod,
          openingBalanceMinor: 100000,
        ),
      );

      final overview = await _overview(c);
      final wb = overview.wallets.single;
      expect(wb.walletCurrency, AppCurrency.jod);
      expect(wb.walletCurrencyBalanceMinor, 101000);
      expect(wb.balanceMinor, 20200);
      expect(overview.totalMinor, 20200);
    },
  );

  test(
    'AC-10.5 #95: a missing rate leaves the wallet balance and nulls the total',
    () async {
      await seedWallet(
        db,
        id: 'w1',
        currency: 'JOD',
        openingBalanceMinor: 100000,
      );
      final c = _container(db, rates: {});

      await _rec(
        c,
        IncomeExpenseType.income,
        '1',
        walletOf(
          id: 'w1',
          currency: CurrencyCode.jod,
          openingBalanceMinor: 100000,
        ),
      );

      final overview = await _overview(c);
      final wb = overview.wallets.single;
      expect(wb.walletCurrencyBalanceMinor, 101000);
      expect(wb.balanceMinor, isNull);
      expect(overview.totalMinor, isNull);
    },
  );

  test('C1 #96: two wallets sum into the total', () async {
    await seedWallet(db, id: 'w1', currency: 'USD', openingBalanceMinor: 10000);
    await seedWallet(db, id: 'w2', currency: 'USD', openingBalanceMinor: 5000);
    final c = _container(db);

    await _rec(c, IncomeExpenseType.income, '1', walletOf(id: 'w1'));
    await _rec(
      c,
      IncomeExpenseType.expense,
      '2',
      walletOf(id: 'w2', openingBalanceMinor: 5000),
    );

    final overview = await _overview(c);
    expect(overview.wallets.length, 2);
    final w1Bal = overview.wallets.firstWhere((w) => w.wallet.id == 'w1');
    final w2Bal = overview.wallets.firstWhere((w) => w.wallet.id == 'w2');
    expect(w1Bal.walletCurrencyBalanceMinor, 10100);
    expect(w2Bal.walletCurrencyBalanceMinor, 4800);
    expect(overview.totalMinor, 14900);
  });

  test(
    'P-13 #97: an undecodable transaction row makes the overview an error',
    () async {
      await seedWallet(db, id: 'w1', currency: 'USD');
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'corrupt-1',
              kind: 'expense',
              date: LocalDate(2026, 12, 1),
              walletId: const Value('w1'),
              categoryId: const Value('def-food'),
              amountMinor: const Value(0),
              currency: const Value('USD'),
            ),
          );
      final c = _container(db);

      c.listen(walletsOverviewProvider, (_, _) {});
      AsyncValue<WalletsOverview>? state;
      for (var i = 0; i < 20; i++) {
        state = c.read(walletsOverviewProvider);
        if (state is! AsyncLoading) {
          break;
        }
        await Future<void>.delayed(Duration.zero);
      }
      expect(state, isA<AsyncError>());
    },
  );
}
