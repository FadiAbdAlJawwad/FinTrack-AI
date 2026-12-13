import '../../l10n/app_localizations.dart';

enum MessageId { msg06, msg16 }

String messageText(AppLocalizations loc, MessageId id) => switch (id) {
  MessageId.msg06 => loc.overdraftConfirmMessage,
  MessageId.msg16 => loc.unknownError,
};
