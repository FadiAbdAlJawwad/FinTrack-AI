import 'package:fin_track_ai/core/routing/app_routes.dart';
import 'package:fin_track_ai/core/routing/landing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('landingAfterAuth', () {
    test('AC-01.6 #48: no active wallet lands on wallet creation', () async {
      final result = await landingAfterAuth(() async => false);
      expect(result, '${AppRoutes.walletsScreen}?$createWalletQueryKey=1');
    });

    test('AC-01.7 #49: a user with an active wallet lands on home', () async {
      final result = await landingAfterAuth(() async => true);
      expect(result, AppRoutes.homeScreen);
    });

    test('D4 #50: a failed probe lands on home', () async {
      final result = await landingAfterAuth(() async => throw StateError('x'));
      expect(result, AppRoutes.homeScreen);
    });
  });
}
