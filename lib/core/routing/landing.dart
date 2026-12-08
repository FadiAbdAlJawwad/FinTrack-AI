import 'package:flutter/foundation.dart';

import 'app_routes.dart';

/// D5: query key that asks WalletsScreen to open the add-wallet sheet once.
const String createWalletQueryKey = 'create';

/// AC-01.6, AC-01.7, P-10, D4: where a signed-in user goes when leaving an auth screen.
/// No active wallet → '${AppRoutes.walletsScreen}?create=1'; otherwise AppRoutes.homeScreen.
/// Any error from [hasActiveWallet] → AppRoutes.homeScreen and debugPrint of the error's runtimeType only
/// (degraded landing, never a crash; the error text is never printed).
Future<String> landingAfterAuth(Future<bool> Function() hasActiveWallet) async {
  final bool hasWallet;
  try {
    hasWallet = await hasActiveWallet();
  } on Object catch (e) {
    debugPrint('[Landing] wallet probe failed: ${e.runtimeType}');
    return AppRoutes.homeScreen;
  }
  return hasWallet
      ? AppRoutes.homeScreen
      : '${AppRoutes.walletsScreen}?$createWalletQueryKey=1';
}
