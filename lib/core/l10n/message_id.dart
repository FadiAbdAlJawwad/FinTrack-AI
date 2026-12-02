import '../../l10n/app_localizations.dart';

enum MessageId { msg16 }

String messageText(AppLocalizations loc, MessageId id) => switch (id) {
  MessageId.msg16 => loc.unknownError,
};
