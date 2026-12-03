import 'dart:async';

import 'package:fin_track_ai/core/l10n/message_id.dart';
import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/database_factory.dart';
import 'package:fin_track_ai/data/drift/drift_unit_of_work.dart';
import 'package:fin_track_ai/data/drift/drift_wallet_store.dart';
import 'package:fin_track_ai/data/drift/wallets_writer.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/persistence/unit_of_work.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/wallets/wallet.dart';
import 'package:fin_track_ai/domain/wallets/wallet_store.dart';
import 'package:fin_track_ai/features/auth/domain/models/user_model.dart';
import 'package:fin_track_ai/features/auth/presentation/state/auth_controller.dart';
import 'package:fin_track_ai/features/transactions/data/repositories/firestore_transaction_repository.dart';
import 'package:fin_track_ai/features/transactions/domain/models/transaction_model.dart';
import 'package:fin_track_ai/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:fin_track_ai/features/wallets/data/repositories/firestore_wallet_repository.dart';
import 'package:fin_track_ai/features/wallets/domain/models/wallet_model.dart';
import 'package:fin_track_ai/features/wallets/domain/repositories/wallet_repository.dart';
import 'package:fin_track_ai/features/wallets/presentation/widgets/add_wallet_sheet.dart';
import 'package:fin_track_ai/features/wallets/presentation/widgets/wallet_icon_selector.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class FixedTxRepository extends Fake implements TransactionRepository {
  @override
  Stream<List<TransactionModel>> getTransactionsStream() => Stream.value([]);
}

class FakeWalletRepo implements WalletRepository {
  @override
  Future<String> addWallet(WalletModel wallet) async => 'id_123';
  @override
  Future<void> deleteWallet(String id) async {}
  @override
  Stream<List<WalletModel>> getWalletsStream() => Stream.value([]);
  @override
  Future<void> upsertWallet(String id, WalletModel wallet) async {}
}

class PassThroughUnitOfWork implements UnitOfWork {
  @override
  Future<T> run<T>(Future<T> Function() action) => action();
}

class FakeWalletStore implements WalletStore {
  FakeWalletStore({this.activeNamesResult = const [], this.onCreate});

  final List<String> activeNamesResult;
  final Future<void> Function(Wallet wallet)? onCreate;
  final List<Wallet> createdWallets = [];

  @override
  Future<List<String>> activeNames() async => activeNamesResult;

  @override
  Future<void> create(Wallet wallet) async {
    createdWallets.add(wallet);
    if (onCreate != null) {
      await onCreate!(wallet);
    }
  }

  @override
  Stream<List<Wallet>> watchActive() => Stream.value([]);
}

Widget createTestApp({AppDatabase? db, WalletStore? fakeStore}) {
  return ProviderScope(
    overrides: [
      currentUserProvider.overrideWithValue(
        const UserModel(uid: 'u1', email: 'a@b.c', fullName: 'A B'),
      ),
      walletRepositoryProvider.overrideWithValue(FakeWalletRepo()),
      transactionRepositoryProvider.overrideWithValue(FixedTxRepository()),
      if (db != null) databaseProvider.overrideWith((ref) async => db),
      if (fakeStore != null) ...[
        walletStoreProvider.overrideWith((ref) async => fakeStore),
        unitOfWorkProvider.overrideWith((ref) async => PassThroughUnitOfWork()),
      ],
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showAddWalletSheet(context),
            child: const Text('Open Sheet'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('AddWalletSheet', () {
    testWidgets(
      'AC-03.2: Save is enabled with empty fields; tapping it shows walletFieldRequired under name, kind, currency and balance; no wallet stored',
      (tester) async {
        final db = openInMemory();
        addTearDown(db.close);

        await tester.pumpWidget(createTestApp(db: db));
        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        final saveButton = find.widgetWithText(ElevatedButton, 'Create Wallet');
        expect(tester.widget<ElevatedButton>(saveButton).onPressed, isNotNull);

        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        final loc = lookupAppLocalizations(const Locale('en'));
        expect(find.text(loc.walletFieldRequired), findsNWidgets(4));

        final count = await db.select(db.wallets).get();
        expect(count, isEmpty);
      },
    );

    testWidgets(
      'AC-03.2: only balance empty → walletFieldRequired under balance only; no wallet stored',
      (tester) async {
        final db = openInMemory();
        addTearDown(db.close);

        await tester.pumpWidget(createTestApp(db: db));
        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'My Wallet');
        await tester.tap(find.widgetWithText(ChoiceChip, 'Cash'));
        await tester.tap(find.widgetWithText(ChoiceChip, 'ILS (₪)'));
        await tester.pumpAndSettle();

        final saveButton = find.widgetWithText(ElevatedButton, 'Create Wallet');
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        final loc = lookupAppLocalizations(const Locale('en'));
        expect(find.text(loc.walletFieldRequired), findsOneWidget);

        final count = await db.select(db.wallets).get();
        expect(count, isEmpty);
      },
    );

    testWidgets(
      'AC-03.5: active "Cash" seeded; "  cAsH " + valid kind/currency/balance → walletNameExists; sheet stays open; 1 wallet stored',
      (tester) async {
        final db = openInMemory();
        addTearDown(db.close);

        final uow = DriftUnitOfWork(db);
        final writer = WalletsWriter(db, DateTime.now);
        await uow.run(() async {
          await writer.create(
            WalletDto(
              id: 'w1',
              name: 'Cash',
              kind: 'cash',
              currency: 'ILS',
              openingBalanceMinor: 1000,
              status: 'active',
              createdOn: LocalDate(2026, 1, 1),
              hasTransactions: false,
              deleted: false,
            ),
          );
        });

        await tester.pumpWidget(createTestApp(db: db));
        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, '  cAsH ');
        await tester.tap(find.widgetWithText(ChoiceChip, 'Cash'));
        await tester.tap(find.widgetWithText(ChoiceChip, 'ILS (₪)'));
        await tester.enterText(find.byType(TextField).at(1), '100');
        await tester.pumpAndSettle();

        final saveButton = find.widgetWithText(ElevatedButton, 'Create Wallet');
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        final loc = lookupAppLocalizations(const Locale('en'));
        expect(find.text(loc.walletNameExists), findsOneWidget);
        expect(find.byType(AddWalletSheet), findsOneWidget);

        final count = await db.select(db.wallets).get();
        expect(count, hasLength(1));
      },
    );

    testWidgets(
      'AC-03.1: "  Vacation Fund  ", cash, ILS, "500" → sheet closes; one wallet: name "Vacation Fund", WalletKind.cash, Money(50000, CurrencyCode.ils)',
      (tester) async {
        final db = openInMemory();
        addTearDown(db.close);

        await tester.pumpWidget(createTestApp(db: db));
        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField).first,
          '  Vacation Fund  ',
        );
        await tester.tap(find.widgetWithText(ChoiceChip, 'Cash'));
        await tester.tap(find.widgetWithText(ChoiceChip, 'ILS (₪)'));
        await tester.enterText(find.byType(TextField).at(1), '500');
        await tester.pumpAndSettle();

        final saveButton = find.widgetWithText(ElevatedButton, 'Create Wallet');
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(find.byType(AddWalletSheet), findsNothing);

        final store = DriftWalletStore(db, WalletsWriter(db, DateTime.now));
        final wallets = (await tester.runAsync(
          () => store.watchActive().first,
        ))!;
        expect(wallets, hasLength(1));
        final wallet = wallets.first;
        expect(wallet.name.value, 'Vacation Fund');
        expect(wallet.kind, WalletKind.cash);
        expect(wallet.openingBalance, const Money(50000, CurrencyCode.ils));
      },
    );

    testWidgets('AC-03.1: kind Bank Account is stored as WalletKind.bank', (
      tester,
    ) async {
      final db = openInMemory();
      addTearDown(db.close);

      await tester.pumpWidget(createTestApp(db: db));
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Bank Wallet');
      await tester.tap(find.widgetWithText(ChoiceChip, 'Bank Account'));
      await tester.tap(find.widgetWithText(ChoiceChip, 'USD (\$)'));
      await tester.enterText(find.byType(TextField).at(1), '10');
      await tester.pumpAndSettle();

      final saveButton = find.widgetWithText(ElevatedButton, 'Create Wallet');
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      final store = DriftWalletStore(db, WalletsWriter(db, DateTime.now));
      final wallets = (await tester.runAsync(() => store.watchActive().first))!;
      expect(wallets.first.kind, WalletKind.bank);
    });

    testWidgets(
      'AC-03.1: "12.345" with JOD is stored as Money(12345, CurrencyCode.jod)',
      (tester) async {
        final db = openInMemory();
        addTearDown(db.close);

        await tester.pumpWidget(createTestApp(db: db));
        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'JOD Wallet');
        await tester.tap(find.widgetWithText(ChoiceChip, 'Cash'));
        await tester.tap(find.widgetWithText(ChoiceChip, 'JOD (JD)'));
        await tester.enterText(find.byType(TextField).at(1), '12.345');
        await tester.pumpAndSettle();

        final saveButton = find.widgetWithText(ElevatedButton, 'Create Wallet');
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        final store = DriftWalletStore(db, WalletsWriter(db, DateTime.now));
        final wallets = (await tester.runAsync(
          () => store.watchActive().first,
        ))!;
        expect(
          wallets.first.openingBalance,
          const Money(12345, CurrencyCode.jod),
        );
      },
    );

    testWidgets(
      'AC-03.2: "12.345.67" → invalidAmount shown after Save; no wallet stored',
      (tester) async {
        final db = openInMemory();
        addTearDown(db.close);

        await tester.pumpWidget(createTestApp(db: db));
        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'Wallet');
        await tester.tap(find.widgetWithText(ChoiceChip, 'Cash'));
        await tester.tap(find.widgetWithText(ChoiceChip, 'USD (\$)'));
        await tester.enterText(find.byType(TextField).at(1), '12.345.67');
        await tester.pumpAndSettle();

        final saveButton = find.widgetWithText(ElevatedButton, 'Create Wallet');
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        final loc = lookupAppLocalizations(const Locale('en'));
        expect(find.text(loc.invalidAmount), findsOneWidget);

        final count = await db.select(db.wallets).get();
        expect(count, isEmpty);
      },
    );

    testWidgets(
      'P-14: valid input, fake store create awaits a Completer → Save disabled while pending; create called once',
      (tester) async {
        final completer = Completer<void>();
        final fakeStore = FakeWalletStore(onCreate: (_) => completer.future);

        await tester.pumpWidget(createTestApp(fakeStore: fakeStore));
        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'Wallet');
        await tester.tap(find.widgetWithText(ChoiceChip, 'Cash'));
        await tester.tap(find.widgetWithText(ChoiceChip, 'USD (\$)'));
        await tester.enterText(find.byType(TextField).at(1), '100');
        await tester.pumpAndSettle();

        final saveButton = find.widgetWithText(ElevatedButton, 'Create Wallet');
        await tester.tap(saveButton);
        await tester.pump();

        final saveButtonWidget = tester.widget<ElevatedButton>(saveButton);
        expect(saveButtonWidget.onPressed, isNull);
        expect(fakeStore.createdWallets, hasLength(1));

        completer.complete();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'MSG-16: fake store create throws StateError("db-secret-detail") → sheet stays open; SnackBar text == messageText(loc, MessageId.msg16); no text contains "db-secret-detail"',
      (tester) async {
        final fakeStore = FakeWalletStore(
          onCreate: (_) async => throw StateError('db-secret-detail'),
        );

        await tester.pumpWidget(createTestApp(fakeStore: fakeStore));
        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'Wallet');
        await tester.tap(find.widgetWithText(ChoiceChip, 'Cash'));
        await tester.tap(find.widgetWithText(ChoiceChip, 'USD (\$)'));
        await tester.enterText(find.byType(TextField).at(1), '100');
        await tester.pumpAndSettle();

        final saveButton = find.widgetWithText(ElevatedButton, 'Create Wallet');
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(find.byType(AddWalletSheet), findsOneWidget);

        final loc = lookupAppLocalizations(const Locale('en'));
        final expectedMsg = messageText(loc, MessageId.msg16);
        expect(find.text(expectedMsg), findsOneWidget);
        expect(find.textContaining('db-secret-detail'), findsNothing);
      },
    );

    testWidgets('P-26: the sheet contains no WalletIconSelector', (
      tester,
    ) async {
      await tester.pumpWidget(createTestApp());
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.byType(WalletIconSelector), findsNothing);
    });

    testWidgets(
      '#19 (moved from wallet_edit_sheet_test): no "0/50" counter, WALLET NAME is a plain Text, close icon pops the sheet',
      (tester) async {
        await tester.pumpWidget(createTestApp());
        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        expect(find.text('0/50'), findsNothing);
        final loc = lookupAppLocalizations(const Locale('en'));
        expect(find.text(loc.walletNameLabel), findsOneWidget);

        final closeButton = find.byIcon(Icons.close);
        expect(closeButton, findsOneWidget);
        await tester.tap(closeButton);
        await tester.pumpAndSettle();

        expect(find.byType(AddWalletSheet), findsNothing);
      },
    );
  });
}
