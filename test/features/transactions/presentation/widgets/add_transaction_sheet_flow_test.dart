import 'package:fin_track_ai/core/providers/clock_provider.dart';
import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/transaction.dart';
import 'package:fin_track_ai/domain/transactions/transaction_store.dart';
import 'package:fin_track_ai/features/transactions/domain/models/transaction_model.dart';
import 'package:fin_track_ai/features/transactions/presentation/widgets/add_transaction_bottom_sheet.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../support/drift_test_harness.dart';

class _ThrowingStore implements TransactionStore {
  @override
  Stream<List<Transaction>> watchAll() => Stream.value(const []);

  @override
  Future<Money> balanceOf(String walletId) async =>
      const Money(0, CurrencyCode.usd);

  @override
  Future<void> create(Transaction transaction) async =>
      throw StateError('boom');
}

Widget _app(ProviderContainer c, {TransactionDraft? draft}) {
  return UncontrolledProviderScope(
    container: c,
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => AddTransactionBottomSheet(prefillDraft: draft),
            ),
            child: const Text('Open Sheet'),
          ),
        ),
      ),
    ),
  );
}

Future<void> _open(
  WidgetTester tester,
  ProviderContainer c, {
  TransactionDraft? draft,
}) async {
  await tester.pumpWidget(_app(c, draft: draft));
  await tester.tap(find.text('Open Sheet'));
  await tester.pumpAndSettle();
}

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));

  group('AddTransactionSheetFlow', () {
    testWidgets('AC-05.1 #65: a valid expense is saved and the sheet closes', (
      tester,
    ) async {
      final db = openTestDb();
      await seedWallet(
        db,
        id: 'w1',
        currency: 'ILS',
        openingBalanceMinor: 10000,
      );
      await seedCategory(db, id: 'def-food', type: 'expense');
      final c = containerFor(db);

      await _open(tester, c);
      await tester.tap(find.text(loc.expense));
      await tester.enterText(find.byKey(const ValueKey('tx-amount')), '25.50');
      await tester.tap(find.widgetWithText(ChoiceChip, 'def-food'));
      await tester.tap(find.byKey(const ValueKey('tx-save')));
      await tester.pumpAndSettle();

      final rows = await db.select(db.transactions).get();
      expect(rows, hasLength(1));
      final row = rows.first;
      expect(row.walletId, 'w1');
      expect(row.kind, 'expense');
      expect(row.amountMinor, 2550);
      expect(row.categoryId, 'def-food');
      expect(row.date, LocalDate(2026, 12, 10));
      expect(row.note, isNull);
      expect(find.byKey(const ValueKey('tx-save')), findsNothing);
    });

    testWidgets(
      'AC-05.3 AC-05.13 P-6 #66: empty manual save marks amount, wallet and category; nothing saved',
      (tester) async {
        final db = openTestDb();
        await seedCategory(db, id: 'def-food', type: 'expense');
        final c = containerFor(db);

        await _open(tester, c);
        await tester.tap(find.byKey(const ValueKey('tx-save')));
        await tester.pumpAndSettle();

        expect(find.text(loc.txTypeRequired), findsNothing);
        expect(find.text(loc.walletFieldRequired), findsNWidgets(3));
        expect(await db.select(db.transactions).get(), isEmpty);
        expect(find.byKey(const ValueKey('tx-save')), findsOneWidget);
      },
    );

    testWidgets('AC-05.4 #67: amount 0 is not positive', (tester) async {
      final db = openTestDb();
      await seedWallet(db, id: 'w1', currency: 'USD');
      await seedCategory(db, id: 'def-food', type: 'expense');
      final c = containerFor(db);

      await _open(tester, c);
      await tester.tap(find.text(loc.expense));
      await tester.enterText(find.byKey(const ValueKey('tx-amount')), '0');
      await tester.tap(find.widgetWithText(ChoiceChip, 'def-food'));
      await tester.tap(find.byKey(const ValueKey('tx-save')));
      await tester.pumpAndSettle();

      expect(find.text(loc.amountNotPositive), findsOneWidget);
      expect(await db.select(db.transactions).get(), isEmpty);
    });

    testWidgets('AC-05.8 #68: Arabic-Indic digits are accepted', (
      tester,
    ) async {
      final db = openTestDb();
      await seedWallet(
        db,
        id: 'w1',
        currency: 'ILS',
        openingBalanceMinor: 100000,
      );
      await seedCategory(db, id: 'def-food', type: 'expense');
      final c = containerFor(db);

      await _open(tester, c);
      await tester.tap(find.text(loc.expense));
      await tester.enterText(
        find.byKey(const ValueKey('tx-amount')),
        '\u0661\u0662\u0665\u066B\u0665',
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'def-food'));
      await tester.tap(find.byKey(const ValueKey('tx-save')));
      await tester.pumpAndSettle();

      final rows = await db.select(db.transactions).get();
      expect(rows, hasLength(1));
      expect(rows.first.amountMinor, 12550);
    });

    testWidgets(
      'AC-05.6 R-11 #69: expense above balance asks MSG-06; cancel saves nothing',
      (tester) async {
        final db = openTestDb();
        await seedWallet(
          db,
          id: 'w1',
          currency: 'USD',
          openingBalanceMinor: 1000,
        );
        await seedCategory(db, id: 'def-food', type: 'expense');
        final c = containerFor(db);

        await _open(tester, c);
        await tester.tap(find.text(loc.expense));
        await tester.enterText(find.byKey(const ValueKey('tx-amount')), '15');
        await tester.tap(find.widgetWithText(ChoiceChip, 'def-food'));
        await tester.tap(find.byKey(const ValueKey('tx-save')));
        await tester.pumpAndSettle();

        expect(find.text(loc.overdraftConfirmTitle), findsOneWidget);
        expect(find.text(loc.overdraftConfirmMessage), findsOneWidget);

        await tester.tap(find.text(loc.cancel));
        await tester.pumpAndSettle();

        expect(await db.select(db.transactions).get(), isEmpty);
        expect(find.byKey(const ValueKey('tx-save')), findsOneWidget);
      },
    );

    testWidgets(
      'AC-05.6 #70: confirming MSG-06 saves and the balance becomes -5 USD',
      (tester) async {
        final db = openTestDb();
        await seedWallet(
          db,
          id: 'w1',
          currency: 'USD',
          openingBalanceMinor: 1000,
        );
        await seedCategory(db, id: 'def-food', type: 'expense');
        final c = containerFor(db);

        await _open(tester, c);
        await tester.tap(find.text(loc.expense));
        await tester.enterText(find.byKey(const ValueKey('tx-amount')), '15');
        await tester.tap(find.widgetWithText(ChoiceChip, 'def-food'));
        await tester.tap(find.byKey(const ValueKey('tx-save')));
        await tester.pumpAndSettle();

        await tester.tap(find.text(loc.overdraftConfirmAction));
        await tester.pumpAndSettle();

        final rows = await db.select(db.transactions).get();
        expect(rows, hasLength(1));
        expect(rows.first.amountMinor, 1500);

        final store = await c.read(transactionStoreProvider.future);
        final balance = await store.balanceOf('w1');
        expect(balance, const Money(-500, CurrencyCode.usd));
        expect(find.byKey(const ValueKey('tx-save')), findsNothing);
      },
    );

    testWidgets('R-11 #71: double tap on save stores one row', (tester) async {
      final db = openTestDb();
      await seedWallet(db, id: 'w1', currency: 'USD');
      await seedCategory(db, id: 'def-salary', type: 'income');
      final c = containerFor(db);

      await _open(tester, c);
      await tester.tap(find.text(loc.income));
      await tester.enterText(find.byKey(const ValueKey('tx-amount')), '5');
      await tester.tap(find.widgetWithText(ChoiceChip, 'def-salary'));
      await tester.tap(find.byKey(const ValueKey('tx-save')));
      await tester.tap(find.byKey(const ValueKey('tx-save')));
      await tester.pumpAndSettle();

      final rows = await db.select(db.transactions).get();
      expect(rows, hasLength(1));
    });

    testWidgets(
      'P-11 #72: a voice draft prefills the sheet with the wallet decimals',
      (tester) async {
        final db = openTestDb();
        await seedWallet(db, id: 'w1', currency: 'USD');
        await seedCategory(db, id: 'def-food', type: 'expense');
        final c = containerFor(db);

        const draft = TransactionDraft(
          amount: 12.5,
          title: 'lunch',
          type: TransactionType.expense,
          category: TransactionCategory.food,
        );

        await _open(tester, c, draft: draft);

        final amountTextField = tester.widget<TextField>(
          find.byKey(const ValueKey('tx-amount')),
        );
        expect(amountTextField.controller?.text, '12.50');

        final noteTextField = tester.widget<TextField>(
          find.byKey(const ValueKey('tx-note')),
        );
        expect(noteTextField.controller?.text, 'lunch');

        await tester.tap(find.text(loc.expense));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('tx-save')));
        await tester.pumpAndSettle();

        final rows = await db.select(db.transactions).get();
        expect(rows, hasLength(1));
        final row = rows.first;
        expect(row.amountMinor, 1250);
        expect(row.categoryId, 'def-food');
        expect(row.note, 'lunch');
        expect(row.kind, 'expense');
      },
    );

    testWidgets(
      'P-11 C3 #73: a mismatched draft category is cleared when the type is chosen',
      (tester) async {
        final db = openTestDb();
        await seedWallet(db, id: 'w1', currency: 'USD');
        await seedCategory(db, id: 'def-food', type: 'expense');
        await seedCategory(db, id: 'def-salary', type: 'income');
        final c = containerFor(db);

        const draft = TransactionDraft(
          amount: 5,
          title: '',
          type: TransactionType.expense,
          category: TransactionCategory.salary,
        );

        await _open(tester, c, draft: draft);
        await tester.tap(find.text(loc.expense));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('tx-save')));
        await tester.pumpAndSettle();

        expect(find.text(loc.categoryWrongType), findsNothing);
        expect(find.text(loc.walletFieldRequired), findsOneWidget);
        expect(await db.select(db.transactions).get(), isEmpty);
      },
    );

    testWidgets('AC-05.5 #74: a future date from a draft is invalid', (
      tester,
    ) async {
      final db = openTestDb();
      await seedWallet(db, id: 'w1', currency: 'USD');
      await seedCategory(db, id: 'def-food', type: 'expense');
      final c = containerFor(db);

      final draft = TransactionDraft(
        amount: 5,
        title: '',
        type: TransactionType.expense,
        category: TransactionCategory.food,
        date: DateTime(2026, 12, 11),
      );

      await _open(tester, c, draft: draft);
      await tester.tap(find.byKey(const ValueKey('tx-save')));
      await tester.pumpAndSettle();

      expect(find.text(loc.dateInFuture), findsOneWidget);
      expect(await db.select(db.transactions).get(), isEmpty);
    });

    testWidgets(
      'AC-05.11 #75: a note above 500 characters is not cut and is invalid',
      (tester) async {
        final db = openTestDb();
        await seedWallet(db, id: 'w1', currency: 'USD');
        await seedCategory(db, id: 'def-food', type: 'expense');
        final c = containerFor(db);

        await _open(tester, c);
        await tester.tap(find.text(loc.expense));
        await tester.enterText(find.byKey(const ValueKey('tx-amount')), '5');
        await tester.tap(find.widgetWithText(ChoiceChip, 'def-food'));

        final longNote = 'a' * 501;
        await tester.enterText(find.byKey(const ValueKey('tx-note')), longNote);

        final noteTextField = tester.widget<TextField>(
          find.byKey(const ValueKey('tx-note')),
        );
        expect(noteTextField.controller?.text.length, 501);

        await tester.tap(find.byKey(const ValueKey('tx-save')));
        await tester.pumpAndSettle();

        expect(find.text(loc.noteTooLong), findsOneWidget);
        expect(await db.select(db.transactions).get(), isEmpty);
      },
    );

    testWidgets('P-13 #76: an unexpected store error shows MSG-16 only', (
      tester,
    ) async {
      final db = openTestDb();
      await seedWallet(db, id: 'w1', currency: 'USD');
      await seedCategory(db, id: 'def-salary', type: 'income');

      var txCounter = 0;
      final c = ProviderContainer(
        overrides: [
          databaseProvider.overrideWith((ref) async => db),
          domainClockProvider.overrideWithValue(
            FakeClock(LocalDate(2026, 12, 10)),
          ),
          transactionIdProvider.overrideWithValue(() {
            txCounter++;
            return 't-$txCounter';
          }),
          transactionStoreProvider.overrideWith(
            (ref) async => _ThrowingStore(),
          ),
        ],
      );
      addTearDown(c.dispose);

      await _open(tester, c);
      await tester.tap(find.text(loc.income));
      await tester.enterText(find.byKey(const ValueKey('tx-amount')), '5');
      await tester.tap(find.widgetWithText(ChoiceChip, 'def-salary'));
      await tester.tap(find.byKey(const ValueKey('tx-save')));
      await tester.pumpAndSettle();

      expect(find.text(loc.unknownError), findsOneWidget);
      expect(find.textContaining('boom'), findsNothing);
      expect(find.byKey(const ValueKey('tx-save')), findsOneWidget);
    });
  });
}
