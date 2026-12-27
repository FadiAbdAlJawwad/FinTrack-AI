import 'package:fin_track_ai/features/transactions/domain/models/transaction_model.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/sheet_type.dart';
import 'package:fin_track_ai/features/transactions/presentation/widgets/add_transaction_bottom_sheet.dart';
import 'package:fin_track_ai/features/transactions/presentation/widgets/transaction_type_toggle.dart';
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

Object? selectedType(WidgetTester t) => t
    .widget<TransactionTypeToggle>(find.byType(TransactionTypeToggle))
    .selectedType;

Finder chipIn(String key, String label) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.widgetWithText(ChoiceChip, label),
);

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));

  group('AddSheetType', () {
    testWidgets(
      'AC-05.13 P-4 #40: manual entry opens with Expense, offers three types, and can switch to Income',
      (tester) async {
        final db = openTestDb();
        await seedWallet(db, id: 'w1', currency: 'USD');
        await seedCategory(db, id: 'def-food', type: 'expense');
        await seedCategory(db, id: 'def-salary', type: 'income');
        final c = containerFor(db);

        await _open(tester, c);

        expect(selectedType(tester), SheetType.expense);
        expect(find.byKey(const ValueKey('tx-type-expense')), findsOneWidget);
        expect(find.byKey(const ValueKey('tx-type-income')), findsOneWidget);
        expect(find.byKey(const ValueKey('tx-type-transfer')), findsOneWidget);
        expect(find.widgetWithText(ChoiceChip, 'def-food'), findsOneWidget);
        expect(find.widgetWithText(ChoiceChip, 'def-salary'), findsNothing);

        await _tapVisible(tester, find.byKey(const ValueKey('tx-type-income')));

        expect(selectedType(tester), SheetType.income);
        expect(find.widgetWithText(ChoiceChip, 'def-salary'), findsOneWidget);
        expect(find.widgetWithText(ChoiceChip, 'def-food'), findsNothing);
      },
    );

    testWidgets(
      'AC-05.2 P-12 I-20 AC-07.4 #41: a draft opens with no type and no Transfer option; save shows the type error',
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

        expect(selectedType(tester), isNull);
        expect(find.byKey(const ValueKey('tx-type-transfer')), findsNothing);
        expect(find.byKey(const ValueKey('tx-type-expense')), findsOneWidget);
        expect(find.byKey(const ValueKey('tx-type-income')), findsOneWidget);

        await _tapVisible(tester, find.byKey(const ValueKey('tx-save')));

        expect(find.text(loc.txTypeRequired), findsOneWidget);
        expect(await db.select(db.transactions).get(), isEmpty);
        expect(find.byKey(const ValueKey('tx-save')), findsOneWidget);
      },
    );

    testWidgets(
      'P-4 AC-06.1 P-8 #42: Transfer shows source, destination, sent and fee, and hides the category',
      (tester) async {
        final db = openTestDb();
        await seedWallet(db, id: 'w1', currency: 'USD');
        await seedWallet(db, id: 'w2', currency: 'USD');
        await seedCategory(db, id: 'def-food', type: 'expense');
        final c = containerFor(db);

        await _open(tester, c);

        await _tapVisible(
          tester,
          find.byKey(const ValueKey('tx-type-transfer')),
        );

        expect(selectedType(tester), SheetType.transfer);
        expect(find.text(loc.transferFromWallet), findsOneWidget);
        expect(find.text(loc.transferToWallet), findsOneWidget);
        expect(find.text(loc.transferAmountSent), findsOneWidget);
        expect(find.text(loc.transferFee), findsOneWidget);
        expect(find.byKey(const ValueKey('tx-from-wallet')), findsOneWidget);
        expect(find.byKey(const ValueKey('tx-to-wallet')), findsOneWidget);
        expect(find.byKey(const ValueKey('tx-amount')), findsOneWidget);
        expect(find.byKey(const ValueKey('tx-fee')), findsOneWidget);
        expect(find.byKey(const ValueKey('tx-received')), findsNothing);
        expect(find.text(loc.category), findsNothing);
        expect(find.widgetWithText(ChoiceChip, 'def-food'), findsNothing);
        expect(chipIn('tx-to-wallet', 'Wallet w1'), findsOneWidget);
        expect(chipIn('tx-to-wallet', 'Wallet w2'), findsOneWidget);
      },
    );

    testWidgets(
      'AC-06.2 AC-06.7 P-8 #43: the received field appears only for a destination in another currency',
      (tester) async {
        final db = openTestDb();
        await seedWallet(db, id: 'w1', currency: 'USD');
        await seedWallet(db, id: 'w2', currency: 'ILS');
        await seedWallet(db, id: 'w3', currency: 'USD');
        final c = containerFor(db);

        await _open(tester, c);
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('tx-type-transfer')),
        );
        await _tapVisible(tester, chipIn('tx-from-wallet', 'Wallet w1'));

        expect(find.byKey(const ValueKey('tx-received')), findsNothing);

        await _tapVisible(tester, chipIn('tx-to-wallet', 'Wallet w2'));

        expect(find.byKey(const ValueKey('tx-received')), findsOneWidget);
        expect(find.text(loc.transferAmountReceived), findsOneWidget);

        await _tapVisible(tester, chipIn('tx-to-wallet', 'Wallet w3'));

        expect(find.byKey(const ValueKey('tx-received')), findsNothing);
      },
    );
  });
}
