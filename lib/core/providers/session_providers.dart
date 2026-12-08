import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../domain/auth/user_document.dart';
import '../../domain/auth/user_document_gateway.dart';

/// OI-18, P-8: removed in B-13.
final userDocumentGatewayProvider = Provider<UserDocumentGateway>(
  (ref) => throw UnimplementedError('C4c'),
);

/// P-12, MSE 29 Q3, AC-01.6, AC-01.7, AC-13.1: runs once per signed-in uid (recomputes with databaseProvider).
/// No signed-in user (databaseProvider null) → completes, writes nothing.
/// Otherwise one UnitOfWork.run(() => store.ensureDefaults(defaultCategories)).
/// Errors propagate (AGENTS: never swallow); C5 shows MSG-16 for them. Local only: never waits for the network.
final ensureDefaultCategoriesProvider = FutureProvider<void>(
  (ref) async => throw UnimplementedError('C4c'),
);

/// MSE 29 W4, OI-18, D3: best-effort user document at session start, independent of category seeding.
/// No signed-in user → null, gateway not called. Otherwise gateway.ensureExists(UserDocumentFields(
/// uid: user.uid, fullName: user.displayName ?? '', email: user.email, photoUrl: user.photoURL)) and returns its result.
/// A typed failure is a value (AsyncData), not an error; callers ignore it by design. Non-Firebase errors propagate.
final ensureUserDocumentProvider = FutureProvider<EnsureUserDocumentResult?>(
  (ref) async => throw UnimplementedError('C4c'),
);
