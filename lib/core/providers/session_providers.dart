import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../data/auth/user_document_writer.dart';
import '../../domain/auth/user_document.dart';
import '../../domain/auth/user_document_gateway.dart';
import '../../domain/categories/default_categories.dart';
import 'database_providers.dart';
import 'firebase_providers.dart';

/// OI-18, P-8: removed in B-13.
final userDocumentGatewayProvider = Provider<UserDocumentGateway>(
  (ref) => FirestoreUserDocumentWriter(ref.watch(firestoreProvider)),
);

/// P-12, MSE 29 Q3, AC-01.6, AC-01.7, AC-13.1: runs once per signed-in uid (recomputes with databaseProvider).
/// No signed-in user (databaseProvider null) → completes, writes nothing.
/// Otherwise one UnitOfWork.run(() => store.ensureDefaults(defaultCategories)).
/// Errors propagate (AGENTS: never swallow); C5 shows MSG-16 for them. Local only: never waits for the network.
final ensureDefaultCategoriesProvider = FutureProvider<void>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  if (db == null) {
    return;
  }
  final uow = await ref.watch(unitOfWorkProvider.future);
  final store = await ref.watch(categoryStoreProvider.future);
  await uow.run(() => store.ensureDefaults(defaultCategories));
});

/// MSE 29 W4, OI-18, D3: best-effort user document at session start, independent of category seeding.
/// No signed-in user → null, gateway not called. Otherwise gateway.ensureExists(UserDocumentFields(
/// uid: user.uid, fullName: user.displayName ?? '', email: user.email, photoUrl: user.photoURL)) and returns its result.
/// A typed failure is a value (AsyncData), not an error; callers ignore it by design. Non-Firebase errors propagate.
final ensureUserDocumentProvider = FutureProvider<EnsureUserDocumentResult?>((
  ref,
) async {
  if (ref.read(authStateChangesProvider).isLoading) {
    await ref.read(authStateChangesProvider.future);
  }
  final uid = ref.watch(
    authStateChangesProvider.select((s) => s.valueOrNull?.uid),
  );
  if (uid == null) {
    return null;
  }
  final user = ref.read(authStateChangesProvider).valueOrNull;
  if (user == null) {
    return null;
  }
  return ref
      .read(userDocumentGatewayProvider)
      .ensureExists(
        UserDocumentFields(
          uid: user.uid,
          fullName: user.displayName ?? '',
          email: user.email,
          photoUrl: user.photoURL,
        ),
      );
});

/// D4: upper bound for the probe's wait; overridden in tests.
final walletProbeTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 5),
);

/// D4, P-10: true when the signed-in user has at least one active wallet (walletStore.activeNames() not empty).
/// Waits until authStateChangesProvider reports firebaseAuth.currentUser's uid, so databaseProvider belongs to
/// that user (a fresh sign-in can reach the router before the provider updates); the wait is bounded by
/// walletProbeTimeoutProvider (TimeoutException). No current user → true (no landing decision to make).
final activeWalletProbeProvider = Provider<Future<bool> Function()>(
  (ref) => () async {
    final uid = ref.read(firebaseAuthProvider).currentUser?.uid;
    if (uid == null) {
      return true;
    }
    final c = Completer<void>();
    final subscription = ref.listen<AsyncValue<User?>>(
      authStateChangesProvider,
      (_, next) {
        if (next.valueOrNull?.uid == uid && !c.isCompleted) {
          c.complete();
        }
      },
      fireImmediately: true,
    );
    try {
      await c.future.timeout(ref.read(walletProbeTimeoutProvider));
    } finally {
      subscription.close();
    }
    final store = await ref.read(walletStoreProvider.future);
    return (await store.activeNames()).isNotEmpty;
  },
);

/// D3, P-12: keeps ensureDefaultCategoriesProvider and ensureUserDocumentProvider alive and running for the
/// session (listens to both; ignores their values; their AsyncError stays readable by C5 for MSG-16).
/// goRouterProvider watches this (C4g).
final sessionHooksProvider = Provider<void>((ref) {
  ref.listen(ensureDefaultCategoriesProvider, (_, _) {});
  ref.listen(ensureUserDocumentProvider, (_, _) {});
});
