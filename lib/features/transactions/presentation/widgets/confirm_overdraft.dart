import 'package:flutter/material.dart';

import '../../../../core/extension/app_sizes.dart';
import '../../../../core/l10n/message_id.dart';

Future<bool> confirmOverdraft(BuildContext context) async {
  final loc = context.loc;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(loc.overdraftConfirmTitle),
      content: Text(messageText(loc, MessageId.msg06)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(loc.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(loc.overdraftConfirmAction),
        ),
      ],
    ),
  );
  return result ?? false;
}
