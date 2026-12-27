import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/features/transactions/presentation/screens/transaction_details.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/record_transaction.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/record_transfer.dart';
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

void main() {
  final enLoc = lookupAppLocalizations(const Locale('en'));

  setUpAll(() async {
    await initializeDateFormatting('ar', null);
    await initializeDateFormatting('en', null);
  });

  group('TransferDetailsFlow', () {
    testWidgets(
      'P-13 C3 #52: a same-currency transfer shows both wallets, the sent amount, and no category, received or fee',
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

        final record = await c.read(recordTransferProvider.future);
        final result = await record(
          from: walletOf(
            id: 'a',
            currency: CurrencyCode.ils,
            openingBalanceMinor: 20000,
          ),
          to: walletOf(
            id: 'b',
            currency: CurrencyCode.ils,
            openingBalanceMinor: 0,
          ),
          amountText: '100',
          date: LocalDate(2026, 12, 10),
        );
        expect(result, const RecordSaved('t-1'));

        await _show(tester, c, 't-1');

        expect(find.text('Wallet a to Wallet b'), findsOneWidget);
        expect(find.text('100.00 ILS'), findsOneWidget);
        expect(find.text(enLoc.transferDetailFrom), findsOneWidget);
        expect(find.text(enLoc.transferDetailTo), findsOneWidget);
        expect(find.text('Wallet a'), findsOneWidget);
        expect(find.text('Wallet b'), findsOneWidget);
        expect(find.text(enLoc.transferType.toUpperCase()), findsOneWidget);
        expect(find.text(enLoc.category), findsNothing);
        expect(find.text(enLoc.transferDetailReceived), findsNothing);
        expect(find.text(enLoc.transferDetailFee), findsNothing);
        expect(find.byIcon(Icons.delete), findsNothing);
        expect(find.byIcon(Icons.edit), findsNothing);
      },
    );

    testWidgets(
      'P-13 C3 #53: a cross-currency transfer with a fee shows received and fee',
      (tester) async {
        final db = openTestDb();
        await seedWallet(
          db,
          id: 'u',
          currency: 'USD',
          openingBalanceMinor: 20000,
        );
        await seedWallet(db, id: 'i', currency: 'ILS', openingBalanceMinor: 0);
        await seedCategory(db, id: 'sys-fees', type: 'expense');
        final c = containerFor(db);

        final record = await c.read(recordTransferProvider.future);
        final result = await record(
          from: walletOf(
            id: 'u',
            currency: CurrencyCode.usd,
            openingBalanceMinor: 20000,
          ),
          to: walletOf(
            id: 'i',
            currency: CurrencyCode.ils,
            openingBalanceMinor: 0,
          ),
          amountText: '100',
          receivedText: '362.00',
          feeText: '2',
          date: LocalDate(2026, 12, 10),
        );
        expect(result, const RecordSaved('t-1'));

        await _show(tester, c, 't-1');

        expect(find.text('100.00 USD'), findsOneWidget);
        expect(find.text(enLoc.transferDetailReceived), findsOneWidget);
        expect(find.text('362.00 ILS'), findsOneWidget);
        expect(find.text(enLoc.transferDetailFee), findsOneWidget);
        expect(find.text('2.00 USD'), findsOneWidget);
      },
    );
  });
}
