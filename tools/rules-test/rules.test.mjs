// Firestore security rules tests. Runs only against the local emulator with
// the demo project id `demo-fintrack-rules-test` (see package.json).
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  serverTimestamp,
  setDoc,
  Timestamp,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

const PROJECT_ID = 'demo-fintrack-rules-test';
let env;

const validUserDoc = (uid = 'alice') => ({
  fullName: 'Alice',
  email: 'alice@example.com',
  createdAt: serverTimestamp(),
  uid,
});

const asAlice = () => env.authenticatedContext('alice').firestore();
const asBob = () => env.authenticatedContext('bob').firestore();
const walletRef = (db, id = 'w1', uid = 'alice') =>
  doc(db, `users/${uid}/wallets/${id}`);
const validWallet = (overrides = {}) => ({
  name: 'Cash',
  kind: 'cash',
  currency: 'USD',
  openingBalanceMinor: 0,
  status: 'active',
  createdOn: '2026-12-06',
  hasTransactions: false,
  deleted: false,
  serverUpdatedAt: serverTimestamp(),
  ...overrides,
});
const seedWallet = (data = validWallet(), id = 'w1', uid = 'alice') =>
  env.withSecurityRulesDisabled((ctx) =>
    setDoc(walletRef(ctx.firestore(), id, uid), data),
  );
const txRef = (db, id = 't1', uid = 'alice') =>
  doc(db, `users/${uid}/transactions/${id}`);
const validTx = (overrides = {}) => ({
  kind: 'expense',
  date: '2026-12-06',
  note: 'Lunch',
  walletId: 'w1',
  categoryId: 'c1',
  amountMinor: 1500,
  currency: 'USD',
  deleted: false,
  serverUpdatedAt: serverTimestamp(),
  ...overrides,
});
const txWithWalletFlag = (db, tx = validTx(), walletId = 'w1') => {
  const batch = writeBatch(db);
  batch.set(txRef(db), tx);
  batch.update(walletRef(db, walletId), { hasTransactions: true, serverUpdatedAt: serverTimestamp() });
  return batch.commit();
};
const seedTx = (data = validTx(), id = 't1', uid = 'alice') =>
  env.withSecurityRulesDisabled((ctx) =>
    setDoc(txRef(ctx.firestore(), id, uid), data),
  );
const archivedWallet = (overrides = {}) =>
  validWallet({ status: 'archived', hasTransactions: true, ...overrides });
const validTransfer = (overrides = {}) => ({
  kind: 'transfer',
  date: '2026-12-06',
  fromWalletId: 'w1',
  toWalletId: 'w2',
  amountSentMinor: 10000,
  sentCurrency: 'USD',
  amountReceivedMinor: 10000,
  receivedCurrency: 'USD',
  deleted: false,
  serverUpdatedAt: serverTimestamp(),
  ...overrides,
});
const validFee = (overrides = {}) =>
  validTx({ categoryId: 'cat-fees', amountMinor: 50, transferId: 't1', ...overrides });
const transferBatch = (
  db,
  { transfer = validTransfer(), fee = null, flagWallets = ['w1', 'w2'] } = {},
) => {
  const batch = writeBatch(db);
  batch.set(txRef(db, 't1'), transfer);
  if (fee) batch.set(txRef(db, 't2'), fee);
  for (const id of flagWallets) {
    batch.update(walletRef(db, id), { hasTransactions: true, serverUpdatedAt: serverTimestamp() });
  }
  return batch.commit();
};
const categoryRef = (db, id = 'c1', uid = 'alice') =>
  doc(db, `users/${uid}/categories/${id}`);
const validCategory = (overrides = {}) => ({
  name: 'Coffee',
  type: 'expense',
  isDefault: false,
  deleted: false,
  serverUpdatedAt: serverTimestamp(),
  ...overrides,
});
const deleteMarker = () => ({ deleted: true, serverUpdatedAt: serverTimestamp() });
const seedCategory = (data = validCategory(), id = 'c1', uid = 'alice') =>
  env.withSecurityRulesDisabled((ctx) =>
    setDoc(categoryRef(ctx.firestore(), id, uid), data),
  );
const budgetRef = (db, id = 'b1', uid = 'alice') =>
  doc(db, `users/${uid}/budgets/${id}`);
const validBudget = (overrides = {}) => ({
  categoryId: 'c1',
  limitMinor: 50000,
  currency: 'USD',
  effectiveFrom: '2026-12',
  deleted: false,
  serverUpdatedAt: serverTimestamp(),
  ...overrides,
});
const preferencesRef = (db, uid = 'alice') =>
  doc(db, `users/${uid}/preferences/main`);
const validPreferences = (overrides = {}) => ({
  displayCurrency: 'USD',
  serverUpdatedAt: serverTimestamp(),
  ...overrides,
}); // no walletAppearance (nullable; null fields are dropped on the wire)
const rateRef = (db, id = '2026-12-06_ILS', uid = 'alice') =>
  doc(db, `users/${uid}/rates/${id}`);
const validRate = (overrides = {}) => ({
  date: '2026-12-06',
  currency: 'ILS',
  perUsdMicros: 3650000,
  deleted: false,
  serverUpdatedAt: serverTimestamp(),
  ...overrides,
});
const seedBudget = (data = validBudget(), id = 'b1', uid = 'alice') =>
  env.withSecurityRulesDisabled((ctx) =>
    setDoc(budgetRef(ctx.firestore(), id, uid), data),
  );
const seedPreferences = (data = validPreferences(), uid = 'alice') =>
  env.withSecurityRulesDisabled((ctx) =>
    setDoc(preferencesRef(ctx.firestore(), uid), data),
  );

before(async () => {
  env = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

beforeEach(async () => env.clearFirestore());
after(async () => env.cleanup());

describe('wallets v2 create', () => {
  test('I-24 valid wallet create is allowed', async () => {
    await assertSucceeds(
      setDoc(walletRef(asAlice()), validWallet()),
    );
  });

  test('I-24 unknown kind is denied', async () => {
    await assertFails(
      setDoc(walletRef(asAlice()), validWallet({ kind: 'crypto' })),
    );
  });

  test('I-24 unknown currency is denied', async () => {
    await assertFails(
      setDoc(walletRef(asAlice()), validWallet({ currency: 'EUR' })),
    );
  });

  test('I-18 negative opening balance is denied', async () => {
    await assertFails(
      setDoc(walletRef(asAlice()), validWallet({ openingBalanceMinor: -1 })),
    );
  });

  test('I-18 zero opening balance is allowed', async () => {
    await assertSucceeds(
      setDoc(
        walletRef(asAlice()),
        validWallet({ openingBalanceMinor: 0, kind: 'bank' }),
      ),
    );
  });

  test('I-24 extra field is denied', async () => {
    await assertFails(
      setDoc(walletRef(asAlice()), validWallet({ icon: 'payments' })),
    );
  });

  test('P-13 create with hasTransactions true is denied', async () => {
    await assertFails(
      setDoc(walletRef(asAlice()), validWallet({ hasTransactions: true })),
    );
  });

  test('ADR-0010/2 serverUpdatedAt other than request.time is denied', async () => {
    await assertFails(
      setDoc(
        walletRef(asAlice()),
        validWallet({
          serverUpdatedAt: Timestamp.fromDate(new Date('2020-01-01T00:00:00Z')),
        }),
      ),
    );
  });
});

describe('wallets v2 update and delete', () => {
  test('I-23 currency change is denied', async () => {
    await seedWallet();
    await assertFails(
      updateDoc(walletRef(asAlice()), {
        currency: 'JOD',
        serverUpdatedAt: serverTimestamp(),
      }),
    );
  });

  test('ADR-0003 hasTransactions true to false is denied', async () => {
    await seedWallet(validWallet({ hasTransactions: true }));
    await assertFails(
      updateDoc(walletRef(asAlice()), {
        hasTransactions: false,
        serverUpdatedAt: serverTimestamp(),
      }),
    );
  });

  test('AC-04.1 delete marker on a wallet without transactions is allowed', async () => {
    await seedWallet();
    await assertSucceeds(
      updateDoc(walletRef(asAlice()), {
        deleted: true,
        serverUpdatedAt: serverTimestamp(),
      }),
    );
  });

  test('I-14 delete marker on a wallet with transactions is denied', async () => {
    await seedWallet(validWallet({ hasTransactions: true }));
    await assertFails(
      updateDoc(walletRef(asAlice()), {
        deleted: true,
        serverUpdatedAt: serverTimestamp(),
      }),
    );
  });

  test('P-3 delete marker with an extra changed key is denied', async () => {
    await seedWallet();
    await assertFails(
      updateDoc(walletRef(asAlice()), {
        deleted: true,
        name: 'Wallet B',
        serverUpdatedAt: serverTimestamp(),
      }),
    );
  });

  test('P-3 hard delete is denied', async () => {
    await seedWallet();
    await assertFails(deleteDoc(walletRef(asAlice())));
  });

  test('ADR-0003 write to a deleted wallet is denied', async () => {
    await seedWallet(validWallet({ deleted: true }));
    await assertFails(
      updateDoc(walletRef(asAlice()), {
        name: 'Wallet B',
        serverUpdatedAt: serverTimestamp(),
      }),
    );
  });

  test('NFR-08 another user cannot read the wallet', async () => {
    await seedWallet();
    await assertFails(getDoc(walletRef(asBob())));
  });
});

describe('income and expense create', () => {
  test('P-4 expense create with the wallet flag in the same batch is allowed', async () => {
    const db = asAlice();
    await seedWallet();
    await assertSucceeds(txWithWalletFlag(db));
  });

  test('P-4 create without the wallet flag is denied', async () => {
    const db = asAlice();
    await seedWallet();
    await assertFails(setDoc(txRef(db), validTx()));
  });

  test('P-4 income create in an already flagged wallet is allowed', async () => {
    const db = asAlice();
    await seedWallet(validWallet({ hasTransactions: true }));
    await assertSucceeds(setDoc(txRef(db), validTx({ kind: 'income' })));
  });

  test('I-01 zero amount is denied', async () => {
    const db = asAlice();
    await seedWallet();
    await assertFails(txWithWalletFlag(db, validTx({ amountMinor: 0 })));
  });

  test('I-02 non-integer amount is denied', async () => {
    const db = asAlice();
    await seedWallet();
    await assertFails(txWithWalletFlag(db, validTx({ amountMinor: 15.5 })));
  });

  test('I-03 currency other than the wallet currency is denied', async () => {
    const db = asAlice();
    await seedWallet();
    await assertFails(txWithWalletFlag(db, validTx({ currency: 'JOD' })));
  });

  test('ADR-0003 create referencing a missing wallet is denied', async () => {
    const db = asAlice();
    await seedWallet(validWallet({ hasTransactions: true }));
    await assertFails(setDoc(txRef(db), validTx({ walletId: 'w404' })));
  });

  test('ADR-0003 create in a deleted wallet is denied', async () => {
    const db = asAlice();
    await seedWallet(validWallet({ hasTransactions: true, deleted: true }));
    await assertFails(setDoc(txRef(db), validTx()));
  });
});

describe('transactions and archived wallets', () => {
  test('I-13 create in an archived wallet is denied', async () => {
    const db = asAlice();
    await seedWallet(archivedWallet());
    await assertFails(setDoc(txRef(db), validTx()));
  });

  test('I-13 move into an archived wallet is denied', async () => {
    const db = asAlice();
    await seedWallet(validWallet({ hasTransactions: true }));
    await seedWallet(archivedWallet(), 'w2');
    await seedTx();
    await assertFails(
      updateDoc(txRef(db), { walletId: 'w2', serverUpdatedAt: serverTimestamp() }),
    );
  });

  test('ADR-0008 amount edit in an archived wallet is allowed', async () => {
    const db = asAlice();
    await seedWallet(archivedWallet());
    await seedTx();
    await assertSucceeds(
      updateDoc(txRef(db), { amountMinor: 2000, serverUpdatedAt: serverTimestamp() }),
    );
  });

  test('ADR-0008 delete marker in an archived wallet is allowed', async () => {
    const db = asAlice();
    await seedWallet(archivedWallet());
    await seedTx();
    await assertSucceeds(
      updateDoc(txRef(db), { deleted: true, serverUpdatedAt: serverTimestamp() }),
    );
  });

  test('AC-13.4 category change in an archived wallet is allowed', async () => {
    const db = asAlice();
    await seedWallet(archivedWallet());
    await seedTx();
    await assertSucceeds(
      updateDoc(txRef(db), { categoryId: 'c-other', serverUpdatedAt: serverTimestamp() }),
    );
  });

  test('AC-09.8 edit of a deleted transaction is denied', async () => {
    const db = asAlice();
    await seedWallet(validWallet({ hasTransactions: true }));
    await seedTx(validTx({ deleted: true }));
    await assertFails(
      updateDoc(txRef(db), { amountMinor: 2000, serverUpdatedAt: serverTimestamp() }),
    );
  });

  test('P-3 hard delete of a transaction is denied', async () => {
    const db = asAlice();
    await seedWallet(validWallet({ hasTransactions: true }));
    await seedTx();
    await assertFails(deleteDoc(txRef(db)));
  });
});

describe('transfers and fees', () => {
  test('P-4 transfer with fee and both wallet flags in one batch is allowed', async () => {
    const db = asAlice();
    await seedWallet();
    await seedWallet(validWallet(), 'w2');
    await assertSucceeds(transferBatch(db, { fee: validFee() }));
  });

  test('I-04 transfer to the same wallet is denied', async () => {
    const db = asAlice();
    await seedWallet();
    await assertFails(
      transferBatch(db, {
        transfer: validTransfer({ toWalletId: 'w1' }),
        flagWallets: ['w1'],
      }),
    );
  });

  test('I-01 zero amountSent is denied', async () => {
    const db = asAlice();
    await seedWallet();
    await seedWallet(validWallet(), 'w2');
    await assertFails(
      transferBatch(db, {
        transfer: validTransfer({ amountSentMinor: 0, amountReceivedMinor: 0 }),
      }),
    );
  });

  test('I-13 transfer into an archived wallet is denied', async () => {
    const db = asAlice();
    await seedWallet();
    await seedWallet(archivedWallet(), 'w2');
    await assertFails(transferBatch(db, { flagWallets: ['w1'] }));
  });

  test('P-4 fee without its wallet flag is denied', async () => {
    const db = asAlice();
    await seedWallet();
    await seedWallet(validWallet(), 'w2');
    await seedWallet(validWallet(), 'w3');
    await assertFails(
      transferBatch(db, { fee: validFee({ walletId: 'w3' }) }),
    );
  });

  test('I-05 sentCurrency other than the source wallet currency is denied', async () => {
    const db = asAlice();
    await seedWallet();
    await seedWallet(validWallet(), 'w2');
    await assertFails(
      transferBatch(db, {
        transfer: validTransfer({ sentCurrency: 'JOD' }),
      }),
    );
  });

  test('I-05 same currency with different amounts is denied', async () => {
    const db = asAlice();
    await seedWallet();
    await seedWallet(validWallet(), 'w2');
    await assertFails(
      transferBatch(db, {
        transfer: validTransfer({ amountReceivedMinor: 9000 }),
      }),
    );
  });
});

describe('arrival order and text caps', () => {
  test('AC-04.8 deletion first: the later transaction is denied', async () => {
    const db = asAlice();
    await seedWallet();
    await assertSucceeds(updateDoc(walletRef(db), deleteMarker()));
    await assertFails(txWithWalletFlag(db));
  });

  test('AC-04.8 transaction first: the later deletion is denied', async () => {
    const db = asAlice();
    await seedWallet();
    await assertSucceeds(txWithWalletFlag(db));
    await assertFails(updateDoc(walletRef(db), deleteMarker()));
  });

  test('P-11 wallet name of 51 code points is denied', async () => {
    const db = asAlice();
    await assertFails(
      setDoc(walletRef(db), validWallet({ name: 'a'.repeat(51) })),
    );
  });

  test('P-11 wallet name of 50 emoji code points is allowed', async () => {
    const db = asAlice();
    await assertSucceeds(
      setDoc(walletRef(db), validWallet({ name: '\u{1F4B0}'.repeat(50) })),
    );
  });

  test('P-11 note of 501 code points is denied', async () => {
    const db = asAlice();
    await seedWallet(validWallet({ hasTransactions: true }));
    await assertFails(
      setDoc(txRef(db), validTx({ note: 'a'.repeat(501) })),
    );
  });

  test('P-11 category name of 51 code points is denied', async () => {
    const db = asAlice();
    await assertFails(
      setDoc(categoryRef(db), validCategory({ name: 'a'.repeat(51) })),
    );
  });
});

describe('categories, budgets and preferences', () => {
  test('I-24 valid category create is allowed', async () => {
    const db = asAlice();
    await assertSucceeds(setDoc(categoryRef(db), validCategory()));
  });

  test('I-23 category type change is denied', async () => {
    const db = asAlice();
    await seedCategory();
    await assertFails(
      updateDoc(categoryRef(db), { type: 'income', serverUpdatedAt: serverTimestamp() }),
    );
  });

  test('AC-13.4 delete marker on a custom category is allowed', async () => {
    const db = asAlice();
    await seedCategory();
    await assertSucceeds(updateDoc(categoryRef(db), deleteMarker()));
  });

  test('I-17 valid budget create is allowed', async () => {
    const db = asAlice();
    await assertSucceeds(setDoc(budgetRef(db), validBudget()));
  });

  test('I-17 zero budget limit is denied', async () => {
    const db = asAlice();
    await assertFails(setDoc(budgetRef(db), validBudget({ limitMinor: 0 })));
  });

  test('I-24 valid preferences create is allowed', async () => {
    const db = asAlice();
    await assertSucceeds(setDoc(preferencesRef(db), validPreferences()));
  });

  test('I-24 preferences extra field is denied', async () => {
    const db = asAlice();
    await assertFails(
      setDoc(preferencesRef(db), validPreferences({ theme: 'dark' })),
    );
  });
});

describe('rates', () => {
  test('P-2 rate create is denied until B-12', async () => {
    const db = asAlice();
    await assertFails(setDoc(rateRef(db), validRate()));
  });
});

describe('closed sets, formats and update paths', () => {
  test('I-24 wallet createdOn not in YYYY-MM-DD form is denied', async () => {
    const db = asAlice();
    await assertFails(
      setDoc(walletRef(db), validWallet({ createdOn: '06/12/2026' })),
    );
  });

  test('I-24 wallet status outside the closed set is denied', async () => {
    const db = asAlice();
    await assertFails(
      setDoc(walletRef(db), validWallet({ status: 'frozen' })),
    );
  });

  test('I-24 unknown category systemKey is denied', async () => {
    const db = asAlice();
    await assertFails(
      setDoc(categoryRef(db), validCategory({ isDefault: true, systemKey: 'bonus' })),
    );
  });

  test('I-05 receivedCurrency other than the destination wallet currency is denied', async () => {
    const db = asAlice();
    await seedWallet();
    await seedWallet(validWallet({ currency: 'JOD' }), 'w2');
    await assertFails(transferBatch(db));
  });

  test('ADR-0003 update of a deleted category is denied', async () => {
    const db = asAlice();
    await seedCategory(validCategory({ deleted: true }));
    await assertFails(
      updateDoc(categoryRef(db), { name: 'Tea', serverUpdatedAt: serverTimestamp() }),
    );
  });

  test('I-17 budget limit update is allowed', async () => {
    const db = asAlice();
    await seedBudget();
    await assertSucceeds(
      updateDoc(budgetRef(db), { limitMinor: 60000, serverUpdatedAt: serverTimestamp() }),
    );
  });

  test('I-24 preferences display currency update is allowed', async () => {
    const db = asAlice();
    await seedPreferences();
    await assertSucceeds(
      updateDoc(preferencesRef(db), { displayCurrency: 'JOD', serverUpdatedAt: serverTimestamp() }),
    );
  });

  test('ADR-0003 preferences document other than main is denied', async () => {
    const db = asAlice();
    await assertFails(
      setDoc(doc(db, 'users/alice/preferences/other'), validPreferences()),
    );
  });
});

describe('users', () => {
  const userRef = (db, uid = 'alice') => doc(db, `users/${uid}`);

  test('unauthenticated user cannot read user doc', async () => {
    const anon = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(userRef(anon, 'alice')));
  });

  test("alice cannot read bob's user doc", async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(userRef(ctx.firestore(), 'bob'), validUserDoc('bob'));
    });
    await assertFails(getDoc(userRef(asAlice(), 'bob')));
  });

  test("alice cannot write bob's user doc", async () => {
    await assertFails(
      setDoc(userRef(asAlice(), 'bob'), validUserDoc('bob')),
    );
  });

  test('user create with an extra field is denied', async () => {
    await assertFails(
      setDoc(userRef(asAlice()), { ...validUserDoc('alice'), extraField: true }),
    );
  });

  test('user create with uid != userId is denied', async () => {
    await assertFails(
      setDoc(userRef(asAlice()), validUserDoc('bob')),
    );
  });

  test('user create with fullName longer than 100 is denied', async () => {
    await assertFails(
      setDoc(userRef(asAlice()), { ...validUserDoc('alice'), fullName: 'a'.repeat(101) }),
    );
  });

  test('user create with non-string fullName is denied', async () => {
    await assertFails(
      setDoc(userRef(asAlice()), { ...validUserDoc('alice'), fullName: 12345 }),
    );
  });

  test('user create missing createdAt is denied', async () => {
    const { createdAt, ...withoutCreatedAt } = validUserDoc('alice');
    await assertFails(setDoc(userRef(asAlice()), withoutCreatedAt));
  });

  test('email sign-up document (no baseCurrency) is allowed', async () => {
    await assertSucceeds(
      setDoc(userRef(asAlice()), {
        fullName: 'Alice',
        email: 'alice@example.com',
        createdAt: serverTimestamp(),
        uid: 'alice',
      }),
    );
  });

  test('Google sign-in document is allowed', async () => {
    await assertSucceeds(
      setDoc(userRef(asAlice()), {
        fullName: 'Alice',
        email: 'alice@example.com',
        createdAt: serverTimestamp(),
        photoUrl: null,
        uid: 'alice',
        baseCurrency: 'USD',
      }),
    );
  });

  test('valid Google-shaped create with null email and photoUrl is allowed', async () => {
    await assertSucceeds(
      setDoc(userRef(asAlice()), {
        fullName: 'Alice',
        email: null,
        createdAt: serverTimestamp(),
        photoUrl: null,
        uid: 'alice',
        baseCurrency: 'USD',
      }),
    );
  });

  test('merge-style update of baseCurrency to JOD is allowed', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(userRef(ctx.firestore()), validUserDoc('alice'));
    });
    await assertSucceeds(
      setDoc(userRef(asAlice()), { baseCurrency: 'JOD' }, { merge: true }),
    );
  });

  test('baseCurrency USD is allowed (merge write, like the app)', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(userRef(ctx.firestore()), validUserDoc('alice'));
    });
    await assertSucceeds(
      setDoc(userRef(asAlice()), { baseCurrency: 'USD' }, { merge: true }),
    );
  });

  test('user update changing createdAt is denied', async () => {
    const initialTime = Timestamp.fromDate(new Date('2026-01-01T00:00:00Z'));
    const newTime = Timestamp.fromDate(new Date('2026-02-01T00:00:00Z'));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(userRef(ctx.firestore()), {
        ...validUserDoc('alice'),
        createdAt: initialTime,
      });
    });
    await assertFails(
      updateDoc(userRef(asAlice()), { createdAt: newTime }),
    );
  });

  test('baseCurrency EUR is denied', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(userRef(ctx.firestore()), validUserDoc('alice'));
    });
    await assertFails(
      setDoc(userRef(asAlice()), { baseCurrency: 'EUR' }, { merge: true }),
    );
  });

  test('another user cannot write the user document', async () => {
    const bob = env.authenticatedContext('bob').firestore();
    await assertFails(setDoc(userRef(bob, 'alice'), validUserDoc('alice')));
  });

  test('client delete of the user document is denied', async () => {
    const db = asAlice();
    await assertSucceeds(setDoc(userRef(db), validUserDoc('alice')));
    await assertFails(deleteDoc(userRef(db)));
  });
});

describe('default deny', () => {
  test('unknown top-level collection is denied', async () => {
    await assertFails(setDoc(doc(asAlice(), 'other/x'), { a: 1 }));
  });

  test('unknown user subcollection is denied', async () => {
    await assertFails(setDoc(doc(asAlice(), 'users/alice/secrets/x'), { a: 1 }));
  });
});
