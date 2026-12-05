import 'package:fin_track_ai/data/drift/app_database.dart';
import 'package:fin_track_ai/data/drift/database_factory.dart';
import 'package:fin_track_ai/data/drift/drift_unit_of_work.dart';
import 'package:fin_track_ai/data/drift/drift_wallet_store.dart';
import 'package:fin_track_ai/data/drift/wallets_writer.dart';
import 'package:fin_track_ai/domain/money/currency_code.dart';
import 'package:fin_track_ai/domain/money/money.dart';
import 'package:fin_track_ai/domain/time/clock.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:fin_track_ai/domain/wallets/new_wallet_validation.dart';
import 'package:fin_track_ai/domain/wallets/wallet.dart';
import 'package:fin_track_ai/features/wallets/domain/usecases/create_wallet_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeClock implements Clock {
  const FakeClock(this.today);

  final LocalDate today;

  @override
  LocalDate localToday() => today;
}

void main() {
  late AppDatabase db;
  late DriftUnitOfWork uow;
  late DriftWalletStore store;
  late FakeClock clock;
  late int idCounter;
  late String Function() newId;
  late CreateWalletUseCase useCase;

  setUp(() {
    db = openInMemory();
    uow = DriftUnitOfWork(db);
    store = DriftWalletStore(db, WalletsWriter(db, DateTime.now));
    clock = FakeClock(LocalDate(2026, 12, 2));
    idCounter = 0;
    newId = () {
      idCounter++;
      return 'w-$idCounter';
    };
    useCase = CreateWalletUseCase(uow, store, clock, newId);
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'U1 AC-03.1 valid parameters create wallet and write outbox row',
    () async {
      final result = await useCase(
        name: ' Cash ',
        kind: WalletKind.cash,
        currency: CurrencyCode.ils,
        openingBalanceText: '1.50',
      );

      expect(result, isA<WalletCreated>().having((r) => r.id, 'id', 'w-1'));

      final activeWallets = await store.watchActive().first;
      expect(
        activeWallets,
        equals([
          Wallet(
            id: 'w-1',
            name: (WalletName.parse('Cash') as ValidWalletName).value,
            kind: WalletKind.cash,
            openingBalance: const Money(150, CurrencyCode.ils),
            status: WalletStatus.active,
            createdOn: LocalDate(2026, 12, 2),
            hasTransactions: false,
          ),
        ]),
      );

      final outbox = await db.select(db.outbox).get();
      expect(outbox, hasLength(1));
    },
  );

  test('U2 AC-03.2 null inputs produce WalletRejected with empty errors for all fields', () async {
    final result = await useCase();

    expect(
      result,
      isA<WalletRejected>().having(
        (r) => r.errors,
        'errors',
        equals({
          WalletField.name: WalletFieldError.empty,
          WalletField.kind: WalletFieldError.empty,
          WalletField.currency: WalletFieldError.empty,
          WalletField.openingBalance: WalletFieldError.empty,
        }),
      ),
    );

    final wallets = await db.select(db.wallets).get();
    expect(wallets, isEmpty);

    final outbox = await db.select(db.outbox).get();
    expect(outbox, isEmpty);
  });

  test(
    'U3 AC-03.5 duplicate wallet name case insensitive produces WalletRejected',
    () async {
      await useCase(
        name: 'Cash',
        kind: WalletKind.cash,
        currency: CurrencyCode.ils,
        openingBalanceText: '1.50',
      );

      final secondResult = await useCase(
        name: 'cash',
        kind: WalletKind.cash,
        currency: CurrencyCode.ils,
        openingBalanceText: '1.50',
      );

      expect(
        secondResult,
        isA<WalletRejected>().having(
          (r) => r.errors,
          'errors',
          equals({WalletField.name: WalletFieldError.duplicateName}),
        ),
      );

      final wallets = await db.select(db.wallets).get();
      expect(wallets, hasLength(1));
    },
  );

  test('U4 P-14 concurrent creation of duplicate names results in one WalletCreated and one WalletRejected', () async {
    final results = await Future.wait([
      useCase(
        name: 'Cash',
        kind: WalletKind.cash,
        currency: CurrencyCode.ils,
        openingBalanceText: '1.50',
      ),
      useCase(
        name: 'cash',
        kind: WalletKind.cash,
        currency: CurrencyCode.ils,
        openingBalanceText: '1.50',
      ),
    ]);

    final createdCount = results.whereType<WalletCreated>().length;
    final rejectedCount = results
        .whereType<WalletRejected>()
        .where(
          (r) => _mapEquals(r.errors, {
            WalletField.name: WalletFieldError.duplicateName,
          }),
        )
        .length;

    expect(createdCount, equals(1));
    expect(rejectedCount, equals(1));

    final wallets = await db.select(db.wallets).get();
    expect(wallets, hasLength(1));
  });

  test('U5 P-14 unexpected error during id generation propagates StateError and leaves database empty', () async {
    final failingUseCase = CreateWalletUseCase(
      uow,
      store,
      clock,
      () => throw StateError('ID generation failed'),
    );

    await expectLater(
      failingUseCase(
        name: 'Cash',
        kind: WalletKind.cash,
        currency: CurrencyCode.ils,
        openingBalanceText: '1.50',
      ),
      throwsA(isA<StateError>()),
    );

    final wallets = await db.select(db.wallets).get();
    expect(wallets, isEmpty);

    final outbox = await db.select(db.outbox).get();
    expect(outbox, isEmpty);
  });
}

bool _mapEquals(Map a, Map b) {
  if (a.length != b.length) return false;
  for (final key in a.keys) {
    if (!b.containsKey(key) || a[key] != b[key]) return false;
  }
  return true;
}
