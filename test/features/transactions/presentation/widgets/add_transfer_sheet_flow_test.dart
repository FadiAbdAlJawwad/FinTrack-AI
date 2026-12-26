import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/features/transactions/domain/models/transaction_model.dart';
import 'package:fin_track_ai/features/transactions/presentation/widgets/add_transaction_bottom_sheet.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../support/drift_test_harness.dart';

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

Future<void> _tapVisible(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Finder chipIn(String key, String label) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.widgetWithText(ChoiceChip, label),
);

Future<void> _enter(WidgetTester t, String key, String text) async {
  final finder = find.byKey(ValueKey(key));
  await t.ensureVisible(finder);
  await t.pumpAndSettle();
  await t.enterText(finder, text);
  await t.pumpAndSettle();
}

Future<void> _transfer(
  WidgetTester t, {
  required String from,
  required String to,
}) async {
  await _tapVisible(t, find.byKey(const ValueKey('tx-type-transfer')));
  await _tapVisible(t, chipIn('tx-from-wallet', 'Wallet $from'));
  await _tapVisible(t, chipIn('tx-to-wallet', 'Wallet $to'));
}

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));

  group('AddTransferSheetFlow', () {
    testWidgets(
      'AC-06.1 #44: a same-currency transfer moves the amount and the sheet closes',
      (tester) async {
        final db = openTestDb();
        await seedWallet(
          db,
          id: 'a',
          currency: 'ILS',
          openingBalanceMinor: 20000,
        );
        await seedWallet(db, id: 'b', currency: 'ILS', openingBalanceMinor: 0);
        final c = containerFor(db);

        await _open(tester, c);
        await _transfer(tester, from: 'a', to: 'b');
        await _enter(tester, 'tx-amount', '100');
        await _tapVisible(tester, find.byKey(const ValueKey('tx-save')));

        final rows = await db.select(db.transactions).get();
        expect(rows, hasLength(1));
        expect(rows.first.kind, 'transfer');
        expect(rows.first.id, 't-1');

        final store = await c.read(transactionStoreProvider.future);
        expect(
          await store.balanceOf('a'),
          const Money(10000, CurrencyCode.ils),
        );
        expect(
          await store.balanceOf('b'),
          const Money(10000, CurrencyCode.ils),
        );
        expect(find.byKey(const ValueKey('tx-save')), findsNothing);
      },
    );

    testWidgets(
      'AC-06.2 #45: a cross-currency transfer uses the entered received amount',
      (tester) async {
        final db = openTestDb();
        await seedWallet(
          db,
          id: 'u',
          currency: 'USD',
          openingBalanceMinor: 10000,
        );
        await seedWallet(db, id: 'i', currency: 'ILS', openingBalanceMinor: 0);
        final c = containerFor(db);

        await _open(tester, c);
        await _transfer(tester, from: 'u', to: 'i');
        await _enter(tester, 'tx-amount', '100');
        await _enter(tester, 'tx-received', '362.00');
        await _tapVisible(tester, find.byKey(const ValueKey('tx-save')));

        final store = await c.read(transactionStoreProvider.future);
        expect(await store.balanceOf('u'), const Money(0, CurrencyCode.usd));
        expect(
          await store.balanceOf('i'),
          const Money(36200, CurrencyCode.ils),
        );
        expect(find.byKey(const ValueKey('tx-save')), findsNothing);
      },
    );

    testWidgets(
      'AC-06.4 P-7 #46: a fee is saved with the transfer from the source wallet',
      (tester) async {
        final db = openTestDb();
        await seedWallet(
          db,
          id: 'w1',
          currency: 'USD',
          openingBalanceMinor: 10000,
        );
        await seedWallet(db, id: 'w2', currency: 'USD', openingBalanceMinor: 0);
        await seedCategory(db, id: 'sys-fees', type: 'expense');
        final c = containerFor(db);

        await _open(tester, c);
        await _transfer(tester, from: 'w1', to: 'w2');
        await _enter(tester, 'tx-amount', '50');
        await _enter(tester, 'tx-fee', '2');
        await _tapVisible(tester, find.byKey(const ValueKey('tx-save')));

        final rows = await db.select(db.transactions).get();
        expect(rows.map((r) => r.id).toSet(), {'t-1', 't-1-fee'});
        final feeRow = rows.firstWhere((r) => r.id == 't-1-fee');
        expect(feeRow.kind, 'expense');
        expect(feeRow.walletId, 'w1');
        expect(feeRow.categoryId, 'sys-fees');
        expect(feeRow.amountMinor, 200);
        expect(feeRow.transferId, 't-1');

        final store = await c.read(transactionStoreProvider.future);
        expect(
          await store.balanceOf('w1'),
          const Money(4800, CurrencyCode.usd),
        );
        expect(
          await store.balanceOf('w2'),
          const Money(5000, CurrencyCode.usd),
        );
      },
    );

    testWidgets(
      'AC-06.6 #47: the same wallet as destination is invalid; nothing saved',
      (tester) async {
        final db = openTestDb();
        await seedWallet(db, id: 'w1', currency: 'USD');
        await seedWallet(db, id: 'w2', currency: 'USD');
        final c = containerFor(db);

        await _open(tester, c);
        await _transfer(tester, from: 'w1', to: 'w1');
        await _enter(tester, 'tx-amount', '5');
        await _tapVisible(tester, find.byKey(const ValueKey('tx-save')));

        expect(find.text(loc.transferSameWallet), findsOneWidget);
        expect(await db.select(db.transactions).get(), isEmpty);
        expect(find.byKey(const ValueKey('tx-save')), findsOneWidget);
      },
    );

    testWidgets(
      'AC-06.7 MSE 33 Q1 #48: a cross-currency transfer without received amount is invalid',
      (tester) async {
        final db = openTestDb();
        await seedWallet(db, id: 'u', currency: 'USD');
        await seedWallet(db, id: 'i', currency: 'ILS');
        final c = containerFor(db);

        await _open(tester, c);
        await _transfer(tester, from: 'u', to: 'i');
        await _enter(tester, 'tx-amount', '10');
        await _tapVisible(tester, find.byKey(const ValueKey('tx-save')));

        expect(
          find.descendant(
            of: find.byKey(const ValueKey('tx-received')),
            matching: find.text(loc.walletFieldRequired),
          ),
          findsOneWidget,
        );
        expect(await db.select(db.transactions).get(), isEmpty);
        expect(find.byKey(const ValueKey('tx-save')), findsOneWidget);
      },
    );

    testWidgets(
      'AC-06.8 R-11 P-9 #49: sent plus fee above the balance asks MSG-06; confirming saves',
      (tester) async {
        final db = openTestDb();
        await seedWallet(
          db,
          id: 'w1',
          currency: 'USD',
          openingBalanceMinor: 1000,
        );
        await seedWallet(db, id: 'w2', currency: 'USD', openingBalanceMinor: 0);
        await seedCategory(db, id: 'sys-fees', type: 'expense');
        final c = containerFor(db);

        await _open(tester, c);
        await _transfer(tester, from: 'w1', to: 'w2');
        await _enter(tester, 'tx-amount', '9');
        await _enter(tester, 'tx-fee', '2');
        await _tapVisible(tester, find.byKey(const ValueKey('tx-save')));

        expect(find.text(loc.overdraftConfirmTitle), findsOneWidget);
        expect(find.text(loc.overdraftConfirmMessage), findsOneWidget);
        expect(await db.select(db.transactions).get(), isEmpty);

        await tester.tap(find.text(loc.overdraftConfirmAction));
        await tester.pumpAndSettle();

        final rows = await db.select(db.transactions).get();
        expect(rows, hasLength(2));

        final store = await c.read(transactionStoreProvider.future);
        expect(
          await store.balanceOf('w1'),
          const Money(-100, CurrencyCode.usd),
        );
        expect(await store.balanceOf('w2'), const Money(900, CurrencyCode.usd));
        expect(find.byKey(const ValueKey('tx-save')), findsNothing);
      },
    );
  });
}
