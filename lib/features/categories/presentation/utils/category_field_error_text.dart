import '../../../../domain/categories/category_rules.dart';
import '../../../../l10n/app_localizations.dart';

/// AC-13.3, AC-13.7.
String categoryFieldErrorText(AppLocalizations loc, CategoryFieldError error) =>
    switch (error) {
      CategoryFieldError.empty => loc.categoryNameRequired,
      CategoryFieldError.tooLong => loc.categoryNameTooLong,
      CategoryFieldError.duplicateName => loc.categoryNameExists,
    };
