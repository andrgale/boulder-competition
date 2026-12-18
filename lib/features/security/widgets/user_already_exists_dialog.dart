import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Popup mostrato quando si crea un'utenza con l'email di un utente esistente.
Future<void> showUserAlreadyExistsDialog(BuildContext context) {
  final l10n = AppLocalizations.of(context)!;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.info_outline),
      content: Text(
        l10n.userExistsMessageCustom1, // 'Utente già inserito'
        textAlign: TextAlign.center,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(l10n.permissionOk), // 'OK'
        ),
      ],
    ),
  );
}
