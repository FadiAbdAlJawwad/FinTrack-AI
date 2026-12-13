import 'package:drift/drift.dart' hide isNull;
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/domain/categories/category.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/transactions/income_expense_validation.dart';
import 'package:fin_track_ai/features/transactions/presentation/screens/transaction_details.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/record_transaction.dart';
import 'package:fin_track_ai/domain/wallets/wallet.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../../support/drift_test_harness.dart';

Widget _app(ProviderContainer c, String id, Locale locale) {
  return UncontrolledProviderScope(
    container: c,
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: TransactionDetails(transactionId: id),
    ),
  );
}

Future<void> _show(
  WidgetTester tester,
  ProviderContainer c,
  String id, {
  Locale locale = const Locale('en'),
}) async {
  await tester.pumpWidget(_app(c, id, locale));
  await tester.pumpAndSettle();
}

Future<RecordResult> _record(
  ProviderContainer c, {
  IncomeExpenseType? type,
  String? amountText,
  Wallet? wallet,
  Category? category,
  LocalDate? date,
  String noteText = '',
}) async {
  final record = await c.read(recordTransactionProvider.future);
  final r = await record(
    type: type,
    amountText: amountText,
    wallet: wallet,
    category: category,
    date: date,
    noteText: noteText,
  );
  expect(r, isA<RecordSaved>());
  return r;
}

void main() {
  final enLoc = lookupAppLocalizations(const Locale('en'));
  final arLoc = lookupAppLocalizations(const Locale('ar'));

  setUpAll(() async {
    await initializeDateFormatting('ar', null);
    await initializeDateFormatting('en', null);
  });

  group('TransactionDetailsFlow', () {
    testWidgets(
      'AC-05.7 AC-05.9 #77: an expense shows its amount in the wallet currency and its note',
      (tester) async {
        final db = openTestDb();
        await seedWallet(
          db,
          id: 'w1',
          currency: 'JOD',
          openingBalanceMinor: 2000000,
        );
        await seedCategory(db, id: 'def-food', type: 'expense');
        final c = containerFor(db);

        await _record(
          c,
          type: IncomeExpenseType.expense,
          amountText: '1234.5',
          wallet: walletOf(
            id: 'w1',
            currency: CurrencyCode.jod,
            openingBalanceMinor: 2000000,
          ),
          category: categoryOf(id: 'def-food', type: CategoryType.expense),
          date: LocalDate(2026, 12, 1),
          noteText: 'dinner',
        );

        await _show(tester, c, 't-1');

        final amountFinder = find.text('- 1,234.500 JOD');
        expect(amountFinder, findsOneWidget);

        final textWidget = tester.widget<Text>(amountFinder);
        expect(textWidget.textDirection, TextDirection.ltr);

        expect(find.text('dinner'), findsOneWidget);
        expect(find.text(enLoc.notes), findsOneWidget);
      },
    );

    testWidgets('AC-05.9 #78: the amount text is the same in Arabic', (
      tester,
    ) async {
      final db = openTestDb();
      await seedWallet(
        db,
        id: 'w1',
        currency: 'JOD',
        openingBalanceMinor: 2000000,
      );
      await seedCategory(db, id: 'def-food', type: 'expense');
      final c = containerFor(db);

      await _record(
        c,
        type: IncomeExpenseType.expense,
        amountText: '1234.5',
        wallet: walletOf(
          id: 'w1',
          currency: CurrencyCode.jod,
          openingBalanceMinor: 2000000,
        ),
        category: categoryOf(id: 'def-food', type: CategoryType.expense),
        date: LocalDate(2026, 12, 1),
        noteText: 'dinner',
      );

      await _show(tester, c, 't-1', locale: const Locale('ar'));

      expect(find.text('- 1,234.500 JOD'), findsOneWidget);
      expect(find.text(arLoc.notes), findsOneWidget);
    });

    testWidgets(
      'AC-05.10 #79: the date shows the month name of each language',
      (tester) async {
        final db = openTestDb();
        await seedWallet(db, id: 'w1', currency: 'USD');
        await seedCategory(db, id: 'def-salary', type: 'income');
        final c = containerFor(db);

        await _record(
          c,
          type: IncomeExpenseType.income,
          amountText: '5',
          wallet: walletOf(id: 'w1'),
          category: categoryOf(id: 'def-salary', type: CategoryType.income),
          date: LocalDate(2026, 11, 15),
        );

        await _show(tester, c, 't-1', locale: const Locale('ar'));
        expect(
          find.text('15 \u0646\u0648\u0641\u0645\u0628\u0631 2026'),
          findsOneWidget,
        );

        await _show(tester, c, 't-1', locale: const Locale('en'));
        expect(find.text('15 November 2026'), findsOneWidget);
        expect(find.text('+ 5.00 USD'), findsOneWidget);
        expect(find.text(enLoc.notes), findsNothing);
      },
    );

    testWidgets('P-12 #80: the details screen offers no delete', (
      tester,
    ) async {
      final db = openTestDb();
      await seedWallet(db, id: 'w1', currency: 'USD');
      await seedCategory(db, id: 'def-food', type: 'expense');
      final c = containerFor(db);

      await _record(
        c,
        type: IncomeExpenseType.expense,
        amountText: '1',
        wallet: walletOf(id: 'w1'),
        category: categoryOf(id: 'def-food', type: CategoryType.expense),
        date: LocalDate(2026, 12, 1),
      );

      await _show(tester, c, 't-1');

      expect(find.text(enLoc.delete), findsNothing);
      expect(find.text(enLoc.deleteTransaction), findsNothing);
      expect(find.byIcon(Icons.share), findsOneWidget);
      expect(find.text('- 1.00 USD'), findsOneWidget);
    });

    testWidgets('AC-05.7 #81: an unknown id shows transaction deleted', (
      tester,
    ) async {
      final db = openTestDb();
      await seedWallet(db, id: 'w1', currency: 'USD');
      final c = containerFor(db);

      await _show(tester, c, 'missing');

      expect(find.text(enLoc.transactionDeleted), findsOneWidget);
    });

    testWidgets(
      'P-13 OI-26 #82: a corrupt stored row shows MSG-16 and logs its type only',
      (tester) async {
        final db = openTestDb();
        await seedWallet(db, id: 'w1', currency: 'USD');
        await seedCategory(db, id: 'def-food', type: 'expense');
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

        final c = containerFor(db);
        final logs = <String>[];
        final saved = debugPrint;
        debugPrint = (String? m, {int? wrapWidth}) => logs.add(m ?? '');

        try {
          await _show(tester, c, 'corrupt-1');
          expect(find.text(enLoc.unknownError), findsOneWidget);
          expect(find.textContaining('Corrupt'), findsNothing);
          expect(
            logs,
            contains('errorMessage: unmapped CorruptStoredValueException'),
          );
          expect(logs.any((l) => l.contains('amount')), isFalse);
        } finally {
          debugPrint = saved;
        }
      },
    );
  });
}
