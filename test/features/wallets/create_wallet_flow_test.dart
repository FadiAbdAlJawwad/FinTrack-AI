import 'dart:async';

import 'package:fin_track_ai/core/l10n/message_id.dart';
import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/domain/persistence/unit_of_work.dart';
import 'package:fin_track_ai/domain/wallets/wallet.dart';
import 'package:fin_track_ai/domain/wallets/wallet_store.dart';
import 'package:fin_track_ai/features/currency/domain/models/app_currency.dart';
import 'package:fin_track_ai/features/currency/domain/usecases/money.dart';
import 'package:fin_track_ai/features/currency/presentation/state/currency_controller.dart';
import 'package:fin_track_ai/features/currency/presentation/utils/money_format.dart';
import 'package:fin_track_ai/features/transactions/data/repositories/firestore_transaction_repository.dart';
import 'package:fin_track_ai/features/transactions/domain/models/transaction_model.dart';
import 'package:fin_track_ai/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:fin_track_ai/features/wallets/domain/models/wallet_model.dart';
import 'package:fin_track_ai/features/wallets/domain/models/wallets_overview.dart';
import 'package:fin_track_ai/features/wallets/presentation/screens/wallets_screen.dart';
import 'package:fin_track_ai/features/wallets/presentation/state/wallets_overview_provider.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fin_track_ai/features/wallets/presentation/widgets/wallet_balance_tile.dart';

class FixedTxRepository extends Fake implements TransactionRepository {
  @override
  Stream<List<TransactionModel>> getTransactionsStream() => Stream.value([]);
}

class PassThroughUnitOfWork implements UnitOfWork {
  @override
  Future<T> run<T>(Future<T> Function() action) => action();
}

class FakeWalletStore implements WalletStore {
  int createCalls = 0;

  @override
  Future<List<String>> activeNames() async => [];

  @override
  Future<void> create(Wallet wallet) async {
    createCalls++;
    throw StateError('db-secret-failure-detail');
  }

  @override
  Stream<List<Wallet>> watchActive() => Stream.value([]);
}

class FakeCurrencyController extends CurrencyController {
  @override
  Stream<String> build() async* {
    yield 'USD';
  }
}

void main() {
  testWidgets(
    'MSG-16: from WalletsScreen FAB, store create throws → MSG-16 text shown, exception text not shown',
    (tester) async {
      final fakeStore = FakeWalletStore();
      const emptyOverview = WalletsOverview(
        currency: AppCurrency.usd,
        wallets: [],
        unassignedMinor: 0,
        hasUnassigned: false,
        totalMinor: 0,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            walletStoreProvider.overrideWith((ref) async => fakeStore),
            unitOfWorkProvider.overrideWith(
              (ref) async => PassThroughUnitOfWork(),
            ),
            walletsOverviewProvider.overrideWith(
              (ref) => const AsyncData(emptyOverview),
            ),
            transactionRepositoryProvider.overrideWithValue(
              FixedTxRepository(),
            ),
            currencyControllerProvider.overrideWith(FakeCurrencyController.new),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: WalletsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final fab = find.byType(FloatingActionButton);
      expect(fab, findsOneWidget);
      await tester.tap(fab);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Flow Wallet');
      await tester.tap(find.widgetWithText(ChoiceChip, 'Cash'));
      await tester.tap(find.widgetWithText(ChoiceChip, 'USD (\$)'));
      await tester.enterText(find.byType(TextField).at(1), '100');
      await tester.pumpAndSettle();

      final saveButton = find.widgetWithText(ElevatedButton, 'Create Wallet');
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(fakeStore.createCalls, 1);

      final loc = lookupAppLocalizations(const Locale('en'));
      final expectedMsg = messageText(loc, MessageId.msg16);
      expect(find.text(expectedMsg), findsOneWidget);
      expect(find.textContaining('db-secret-failure-detail'), findsNothing);
    },
  );

  testWidgets(
    'AC-03.1 #27: JOD wallet, opening 500000 minor JOD, no transactions, app currency USD, rate JOD->USD available -> tile shows formatMoney(500000, AppCurrency.jod), not the USD-converted text',
    (tester) async {
      final convertedUsdMinor = convertMinorUnits(
        500000,
        AppCurrency.jod,
        AppCurrency.usd,
        1.41,
      );
      final overview = WalletsOverview(
        currency: AppCurrency.usd,
        wallets: [
          WalletBalance(
            wallet: const WalletModel(
              id: 'jod_wallet',
              name: 'JOD Wallet',
              icon: 'payments',
              type: WalletType.cash,
              openingBalanceMinor: 500000,
              openingBalanceCurrency: AppCurrency.jod,
            ),
            balanceMinor: convertedUsdMinor,
            walletCurrency: AppCurrency.jod,
            walletCurrencyBalanceMinor: 500000,
          ),
        ],
        unassignedMinor: 0,
        hasUnassigned: false,
        totalMinor: convertedUsdMinor,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            walletStoreProvider.overrideWith((ref) async => FakeWalletStore()),
            unitOfWorkProvider.overrideWith(
              (ref) async => PassThroughUnitOfWork(),
            ),
            walletsOverviewProvider.overrideWith((ref) => AsyncData(overview)),
            transactionRepositoryProvider.overrideWithValue(
              FixedTxRepository(),
            ),
            currencyControllerProvider.overrideWith(FakeCurrencyController.new),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: WalletsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(formatMoney(500000, AppCurrency.jod)), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(WalletBalanceTile),
          matching: find.text(formatMoney(convertedUsdMinor, AppCurrency.usd)),
        ),
        findsNothing,
      );
    },
  );
}
