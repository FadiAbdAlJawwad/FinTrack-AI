import 'package:fin_track_ai/core/providers/database_providers.dart';
import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/database_factory.dart';
import 'package:fin_track_ai/data/drift/drift_unit_of_work.dart';
import 'package:fin_track_ai/data/drift/wallets_writer.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/features/auth/domain/models/user_model.dart';
import 'package:fin_track_ai/features/auth/presentation/state/auth_controller.dart';
import 'package:fin_track_ai/features/currency/domain/models/app_currency.dart';
import 'package:fin_track_ai/features/wallets/data/repositories/firestore_wallet_repository.dart';
import 'package:fin_track_ai/features/wallets/domain/models/wallet_model.dart';
import 'package:fin_track_ai/features/wallets/domain/repositories/wallet_repository.dart';
import 'package:fin_track_ai/features/wallets/presentation/state/wallet_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class FakeWalletRepo implements WalletRepository {
  @override
  Future<String> addWallet(WalletModel wallet) async => 'id';
  @override
  Future<void> deleteWallet(String id) async {}
  @override
  Stream<List<WalletModel>> getWalletsStream() => Stream.value([
    const WalletModel(id: 'legacy', name: 'Legacy Cash', icon: 'payments'),
  ]);
  @override
  Future<void> upsertWallet(String id, WalletModel wallet) async {}
}

ProviderContainer makeContainer({
  AppDatabase? db,
  UserModel? user = const UserModel(uid: 'u1', email: 'a@b.c', fullName: 'A B'),
}) {
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWith((ref) async => db),
      currentUserProvider.overrideWithValue(user),
      walletRepositoryProvider.overrideWithValue(FakeWalletRepo()),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('WalletController', () {
    test('P-31: emits store wallets mapped to WalletModel: cash→WalletType.cash icon "payments", bank→WalletType.bank icon "account_balance", eWallet→WalletType.eWallet icon "account_balance_wallet"; isDefault false; openingBalanceCurrency from the wallet currency', () async {
      final db = openInMemory();
      addTearDown(db.close);

      final uow = DriftUnitOfWork(db);
      final writer = WalletsWriter(db, DateTime.now);
      await uow.run(() async {
        await writer.create(
          WalletDto(
            id: 'w1',
            name: 'Cash Wallet',
            kind: 'cash',
            currency: 'ILS',
            openingBalanceMinor: 1000,
            status: 'active',
            createdOn: LocalDate(2026, 1, 1),
            hasTransactions: false,
            deleted: false,
          ),
        );
        await writer.create(
          WalletDto(
            id: 'w2',
            name: 'Bank Wallet',
            kind: 'bank',
            currency: 'USD',
            openingBalanceMinor: 2000,
            status: 'active',
            createdOn: LocalDate(2026, 1, 1),
            hasTransactions: false,
            deleted: false,
          ),
        );
        await writer.create(
          WalletDto(
            id: 'w3',
            name: 'E-Wallet',
            kind: 'eWallet',
            currency: 'JOD',
            openingBalanceMinor: 3000,
            status: 'active',
            createdOn: LocalDate(2026, 1, 1),
            hasTransactions: false,
            deleted: false,
          ),
        );
      });

      final container = makeContainer(db: db);
      container.listen(walletControllerProvider, (_, _) {});

      final models = await container.read(walletControllerProvider.future);
      expect(models, hasLength(3));

      final w1 = models.firstWhere((w) => w.id == 'w1');
      expect(w1.type, WalletType.cash);
      expect(w1.icon, 'payments');
      expect(w1.isDefault, false);
      expect(w1.openingBalanceCurrency, AppCurrency.ils);

      final w2 = models.firstWhere((w) => w.id == 'w2');
      expect(w2.type, WalletType.bank);
      expect(w2.icon, 'account_balance');
      expect(w2.isDefault, false);
      expect(w2.openingBalanceCurrency, AppCurrency.usd);

      final w3 = models.firstWhere((w) => w.id == 'w3');
      expect(w3.type, WalletType.eWallet);
      expect(w3.icon, 'account_balance_wallet');
      expect(w3.isDefault, false);
      expect(w3.openingBalanceCurrency, AppCurrency.jod);
    });

    test(
      'P-25: opening 0 → openingBalanceMinor null; opening 150 → 150',
      () async {
        final db = openInMemory();
        addTearDown(db.close);

        final uow = DriftUnitOfWork(db);
        final writer = WalletsWriter(db, DateTime.now);
        await uow.run(() async {
          await writer.create(
            WalletDto(
              id: 'w1',
              name: 'Zero Balance',
              kind: 'cash',
              currency: 'USD',
              openingBalanceMinor: 0,
              status: 'active',
              createdOn: LocalDate(2026, 1, 1),
              hasTransactions: false,
              deleted: false,
            ),
          );
          await writer.create(
            WalletDto(
              id: 'w2',
              name: 'Positive Balance',
              kind: 'cash',
              currency: 'USD',
              openingBalanceMinor: 150,
              status: 'active',
              createdOn: LocalDate(2026, 1, 1),
              hasTransactions: false,
              deleted: false,
            ),
          );
        });

        final container = makeContainer(db: db);
        container.listen(walletControllerProvider, (_, _) {});

        final models = await container.read(walletControllerProvider.future);
        expect(models, hasLength(2));

        final w1 = models.firstWhere((w) => w.id == 'w1');
        expect(w1.openingBalanceMinor, isNull);

        final w2 = models.firstWhere((w) => w.id == 'w2');
        expect(w2.openingBalanceMinor, 150);
      },
    );

    test('P-31: signed out (databaseProvider → null) → AsyncError', () async {
      final container = makeContainer(db: null, user: null);
      container.listen(walletControllerProvider, (_, _) {});

      await expectLater(
        container.read(walletControllerProvider.future),
        throwsA(anything),
      );
    });
  });
}
