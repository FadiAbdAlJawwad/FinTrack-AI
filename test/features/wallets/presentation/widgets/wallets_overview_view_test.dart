import 'package:fin_track_ai/features/currency/domain/models/app_currency.dart';
import 'package:fin_track_ai/features/transactions/domain/models/transaction_model.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/transaction_controller.dart';
import 'package:fin_track_ai/features/wallets/domain/models/wallet_model.dart';
import 'package:fin_track_ai/features/wallets/domain/models/wallets_overview.dart';
import 'package:fin_track_ai/features/wallets/presentation/state/wallet_controller.dart';
import 'package:fin_track_ai/features/wallets/presentation/widgets/add_wallet_sheet.dart';
import 'package:fin_track_ai/features/wallets/presentation/widgets/wallets_overview_view.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class TestWalletController extends WalletController {
  TestWalletController(this.initialWallets);

  final List<WalletModel> initialWallets;

  @override
  Stream<List<WalletModel>> build() async* {
    yield initialWallets;
  }
}

class TestTransactionController extends TransactionController {
  TestTransactionController(this.transactions);

  final List<TransactionModel> transactions;

  @override
  Stream<List<TransactionModel>> build() async* {
    yield transactions;
  }
}

Widget createTestApp({
  required WalletsOverview overview,
  List<WalletModel> wallets = const [],
  List<TransactionModel> transactions = const [],
}) {
  return ProviderScope(
    overrides: [
      walletControllerProvider.overrideWith(
        () => TestWalletController(wallets),
      ),
      transactionControllerProvider.overrideWith(
        () => TestTransactionController(transactions),
      ),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: WalletsOverviewView(overview: overview)),
    ),
  );
}

void main() {
  group('WalletsOverviewView', () {
    testWidgets(
      '10. The unassigned tile is not tappable: ListTile has onTap == null, tapping opens nothing',
      (tester) async {
        final overview = const WalletsOverview(
          totalMinor: 500,
          currency: AppCurrency.usd,
          wallets: [],
          unassignedMinor: 500,
          hasUnassigned: true,
        );

        await tester.pumpWidget(createTestApp(overview: overview));

        final unassignedTileFinder = find.widgetWithText(
          ListTile,
          'Unassigned transactions',
        );
        expect(unassignedTileFinder, findsOneWidget);

        final tileWidget = tester.widget<ListTile>(unassignedTileFinder);
        expect(tileWidget.onTap, isNull);

        await tester.tap(unassignedTileFinder);
        await tester.pumpAndSettle();

        expect(find.byType(AddWalletSheet), findsNothing);
      },
    );
  });
}
