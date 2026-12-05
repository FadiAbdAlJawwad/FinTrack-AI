import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/corrupt_stored_value_exception.dart';
import 'package:fin_track_ai/data/drift/database_factory.dart';
import 'package:fin_track_ai/data/drift/drift_unit_of_work.dart';
import 'package:fin_track_ai/data/drift/drift_wallet_store.dart';
import 'package:fin_track_ai/data/drift/wallets_writer.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/wallets/wallet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftUnitOfWork uow;
  late WalletsWriter walletsWriter;
  late DriftWalletStore store;

  setUp(() {
    db = openInMemory();
    uow = DriftUnitOfWork(db);
    walletsWriter = WalletsWriter(db, DateTime.now);
    store = DriftWalletStore(db, walletsWriter);
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'T1 AC-03.1 create in run watches active and creates outbox row',
    () async {
      final wallet = Wallet(
        id: 'w1',
        name: (WalletName.parse('My Wallet') as ValidWalletName).value,
        kind: WalletKind.eWallet,
        openingBalance: const Money(50000, CurrencyCode.ils),
        status: WalletStatus.active,
        createdOn: LocalDate(2026, 1, 1),
        hasTransactions: false,
      );

      await uow.run(() async {
        await store.create(wallet);
      });

      final activeWallets = await store.watchActive().first;
      expect(activeWallets, equals([wallet]));

      final outbox = await db.select(db.outbox).get();
      expect(outbox, hasLength(1));
    },
  );

  test('T2 ADR-0010/5 create outside uow run throws StateError', () async {
    final wallet = Wallet(
      id: 'w1',
      name: (WalletName.parse('My Wallet') as ValidWalletName).value,
      kind: WalletKind.eWallet,
      openingBalance: const Money(50000, CurrencyCode.ils),
      status: WalletStatus.active,
      createdOn: LocalDate(2026, 1, 1),
      hasTransactions: false,
    );

    await expectLater(() => store.create(wallet), throwsA(isA<StateError>()));

    final wallets = await db.select(db.wallets).get();
    expect(wallets, isEmpty);
  });

  test('T3 AC-03.5 direct DB rows filtered by status and deleted', () async {
    await db
        .into(db.wallets)
        .insert(
          WalletDto(
            id: 'w1',
            name: 'Cash',
            kind: 'cash',
            currency: 'ILS',
            openingBalanceMinor: 0,
            status: 'active',
            createdOn: LocalDate(2026, 1, 1),
            hasTransactions: false,
            deleted: false,
          ),
        );
    await db
        .into(db.wallets)
        .insert(
          WalletDto(
            id: 'w2',
            name: 'Cash',
            kind: 'cash',
            currency: 'ILS',
            openingBalanceMinor: 0,
            status: 'archived',
            createdOn: LocalDate(2026, 1, 1),
            hasTransactions: false,
            deleted: false,
          ),
        );
    await db
        .into(db.wallets)
        .insert(
          WalletDto(
            id: 'w3',
            name: 'Bank',
            kind: 'bank',
            currency: 'ILS',
            openingBalanceMinor: 0,
            status: 'active',
            createdOn: LocalDate(2026, 1, 1),
            hasTransactions: false,
            deleted: true,
          ),
        );

    final activeNames = await store.activeNames();
    expect(activeNames, equals(['Cash']));

    final activeWallets = await store.watchActive().first;
    expect(activeWallets, hasLength(1));
    expect(activeWallets.first.id, equals('w1'));
  });

  test(
    'T4 ADR-0010/10 corrupt kind throws CorruptStoredValueException',
    () async {
      await db
          .into(db.wallets)
          .insert(
            WalletDto(
              id: 'w1',
              name: 'PayPal',
              kind: 'paypal',
              currency: 'ILS',
              openingBalanceMinor: 0,
              status: 'active',
              createdOn: LocalDate(2026, 1, 1),
              hasTransactions: false,
              deleted: false,
            ),
          );

      await expectLater(
        store.watchActive(),
        emitsError(
          isA<CorruptStoredValueException>()
              .having((e) => e.table, 'table', 'wallets')
              .having((e) => e.column, 'column', 'kind')
              .having((e) => e.rawValue, 'rawValue', 'paypal'),
        ),
      );
    },
  );
}
