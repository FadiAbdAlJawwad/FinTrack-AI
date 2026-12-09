import 'package:fin_track_ai/core/providers/shared_prefs_provider.dart';
import 'package:fin_track_ai/core/routing/app_routes.dart';
import 'package:fin_track_ai/features/currency/data/repositories/firestore_currency_repository.dart';
import 'package:fin_track_ai/features/currency/domain/repositories/currency_repository.dart';
import 'package:fin_track_ai/features/settings/presentation/widgets/app_preferences_section.dart';
import 'package:fin_track_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeCurrencyRepository implements CurrencyRepository {
  @override
  Stream<String> watchBaseCurrency() => Stream.value('USD');

  @override
  Future<void> setBaseCurrency(String currency) async {}
}

Future<void> pumpEntry(WidgetTester tester, Locale locale) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: AppPreferencesSection()),
      ),
      GoRoute(
        path: AppRoutes.categoriesScreen,
        name: AppRoutes.categoriesScreenName,
        builder: (_, _) => const Scaffold(body: Text('categories-route')),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        currencyRepositoryProvider.overrideWithValue(FakeCurrencyRepository()),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ar = lookupAppLocalizations(const Locale('ar'));

  testWidgets(
    'AC-13.1 D13 #73: Settings shows a Categories entry that opens the categories route',
    (tester) async {
      await pumpEntry(tester, const Locale('en'));
      expect(
        find.widgetWithText(ListTile, en.settingsCategories),
        findsOneWidget,
      );

      await tester.tap(find.text(en.settingsCategories));
      await tester.pumpAndSettle();
      expect(find.text('categories-route'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await pumpEntry(tester, const Locale('ar'));
      expect(
        find.widgetWithText(ListTile, ar.settingsCategories),
        findsOneWidget,
      );
    },
  );
}
