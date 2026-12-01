import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../domain/time/clock.dart';

/// Time source, overridable in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final domainClockProvider = Provider<Clock>((ref) {
  throw UnimplementedError();
});
