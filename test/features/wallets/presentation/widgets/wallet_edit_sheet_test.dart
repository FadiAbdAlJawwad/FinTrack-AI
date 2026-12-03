import 'package:fin_track_ai/features/transactions/domain/models/transaction_model.dart';
import 'package:fin_track_ai/features/transactions/presentation/state/transaction_controller.dart';
import 'package:fin_track_ai/features/wallets/domain/models/wallet_model.dart';
import 'package:fin_track_ai/features/wallets/presentation/state/wallet_controller.dart';
import 'package:fin_track_ai/features/wallets/presentation/widgets/add_wallet_sheet.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class TestWalletController extends WalletController {
  TestWalletController(
    this.initialWallets, {
    this.onUpdateWallet,
    this.onDeleteWallet,
  });

  final List<WalletModel> initialWallets;
  final Future<void> Function(WalletModel wallet)? onUpdateWallet;
  final Future<void> Function(String id)? onDeleteWallet;

  @override
  Stream<List<WalletModel>> build() async* {
    yield initialWallets;
  }

  @override
  Future<void> updateWallet(WalletModel wallet) async {
    if (onUpdateWallet != null) {
      await onUpdateWallet!(wallet);
    }
  }

  @override
  Future<void> deleteWallet(String id) async {
    if (onDeleteWallet != null) {
      await onDeleteWallet!(id);
    }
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
  required List<WalletModel> wallets,
  List<TransactionModel> transactions = const [],
  Future<void> Function(WalletModel wallet)? onUpdateWallet,
  Future<void> Function(String id)? onDeleteWallet,
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    overrides: [
      walletControllerProvider.overrideWith(
        () => TestWalletController(
          wallets,
          onUpdateWallet: onUpdateWallet,
          onDeleteWallet: onDeleteWallet,
        ),
      ),
      transactionControllerProvider.overrideWith(
        () => TestTransactionController(transactions),
      ),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showAddWalletSheet(
              context,
              wallet: wallets.isNotEmpty ? wallets.first : null,
            ),
            child: const Text('Open Sheet'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('Wallet Edit Sheet', () {
    testWidgets(
      '19. Redesign checks: no 0/50 counter, plain WALLET NAME Text, close icon pops sheet',
      (tester) async {
        final wallet = const WalletModel(
          id: 'w1',
          name: 'My Wallet',
          icon: 'payments',
          isDefault: false,
        );
        await tester.pumpWidget(createTestApp(wallets: [wallet]));
        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        expect(find.text('0/50'), findsNothing);
        expect(find.text('WALLET NAME'), findsOneWidget);

        // Check WALLET NAME is plain Text
        final texts = tester
            .widgetList<Text>(find.byType(Text))
            .map((e) => e.data)
            .toList();
        expect(texts, contains('WALLET NAME'));

        // Check close icon pops sheet
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();
        expect(find.byType(AddWalletSheet), findsNothing);
      },
    );
  });
}
