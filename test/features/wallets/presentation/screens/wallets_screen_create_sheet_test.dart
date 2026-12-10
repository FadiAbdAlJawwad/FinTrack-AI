import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/database_factory.dart';
import 'package:fin_track_ai/features/currency/domain/models/app_currency.dart';
import 'package:fin_track_ai/features/transactions/data/repositories/firestore_transaction_repository.dart';
import 'package:fin_track_ai/features/transactions/domain/models/transaction_model.dart';
import 'package:fin_track_ai/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:fin_track_ai/features/wallets/domain/models/wallets_overview.dart';
import 'package:fin_track_ai/features/wallets/presentation/screens/wallets_screen.dart';
import 'package:fin_track_ai/features/wallets/presentation/state/wallets_overview_provider.dart';
import 'package:fin_track_ai/features/wallets/presentation/widgets/add_wallet_sheet.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class FixedTxRepository extends Fake implements TransactionRepository {
  @override
  Stream<List<TransactionModel>> getTransactionsStream() => Stream.value([]);
}

Widget createTestApp({required bool openCreateSheet, AppDatabase? db}) {
  const emptyOverview = WalletsOverview(
    currency: AppCurrency.usd,
    wallets: [],
    unassignedMinor: 0,
    hasUnassigned: false,
    totalMinor: 0,
  );

  return ProviderScope(
    overrides: [
      walletsOverviewProvider.overrideWith(
        (ref) => const AsyncValue.data(emptyOverview),
      ),
      transactionRepositoryProvider.overrideWithValue(FixedTxRepository()),
      databaseProvider.overrideWith((ref) async => db),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: WalletsScreen(openCreateSheet: openCreateSheet),
    ),
  );
}

void main() {
  group('WalletsScreen openCreateSheet', () {
    testWidgets(
      'AC-01.6 #51: the add sheet opens once when the screen is asked to',
      (tester) async {
        final db = openInMemory();
        addTearDown(db.close);

        await tester.pumpWidget(createTestApp(openCreateSheet: true, db: db));
        await tester.pumpAndSettle();

        expect(find.byType(AddWalletSheet), findsOneWidget);
      },
    );

    testWidgets('D5 #52: without the flag no sheet opens', (tester) async {
      final db = openInMemory();
      addTearDown(db.close);

      await tester.pumpWidget(createTestApp(openCreateSheet: false, db: db));
      await tester.pumpAndSettle();

      expect(find.byType(AddWalletSheet), findsNothing);
    });

    testWidgets('D5 #53: a rebuild never reopens the sheet', (tester) async {
      final db = openInMemory();
      addTearDown(db.close);

      await tester.pumpWidget(createTestApp(openCreateSheet: true, db: db));
      await tester.pumpAndSettle();

      expect(find.byType(AddWalletSheet), findsOneWidget);

      Navigator.of(tester.element(find.byType(AddWalletSheet))).pop();
      await tester.pumpAndSettle();

      expect(find.byType(AddWalletSheet), findsNothing);

      await tester.pumpWidget(createTestApp(openCreateSheet: true, db: db));
      await tester.pumpAndSettle();

      expect(find.byType(AddWalletSheet), findsNothing);
    });
  });
}
