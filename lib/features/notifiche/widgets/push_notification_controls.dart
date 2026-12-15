import 'package:flutter/material.dart';

import 'package:boulder_competition/l10n/app_localizations.dart';
import '../data/push_notification_sender_service.dart';
import '../models/notification_model.dart';

/// Popup di conferma e invio delle notifiche push agli atleti, condivisi
/// dalle pagine che inviano notifiche al cambio di uno switch (gare). La notifica viene confermata al cambio dello switch e inviata
/// solo dopo il salvataggio.
class PushNotificationPrompt {
  PushNotificationPrompt._();

  static final _sender = PushNotificationSenderService();

  /// Codice (notifications.codice) della notifica con l'id indicato.
  static String? codiceOf(List<NotificationModel> notifications, String? id) {
    if (id == null) return null;
    for (final n in notifications) {
      if (n.id == id) return n.codice;
    }
    return null;
  }

  /// Mostra il popup con il numero di atleti e restituisce true se
  /// l'utente conferma l'invio. [message] riceve codice e numero di soci.
  static Future<bool> confirm({
    required BuildContext context,
    required String? codice,
    required String Function(String codice, String count) message,
    String? competitionId,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    int count;
    try {
      count = (await _sender.countRecipients(
        competitionId: competitionId,
      )).recipients;
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.parametriMessageCustom43(error.toString())),
        ), // 'Impossibile contare i soci attivi: {error}'
      );
      return false;
    }
    if (!context.mounted) return false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.parametriMessageCustom37), // "Invio notifica"
        content: Text(message(codice ?? '—', count.toString())),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.parametriMessageCustom39), // "Non inviare"
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.notifications_active_outlined),
            label: Text(l10n.parametriMessageCustom40), // "Invia notifica"
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  /// Invia la notifica e mostra l'esito in uno snackbar.
  /// Il ScaffoldMessenger va letto prima di eventuali Navigator.pop.
  /// Con [competitionId] la notifica va solo agli iscritti della gara.
  static Future<void> send({
    required ScaffoldMessengerState messenger,
    required AppLocalizations l10n,
    required String? codice,
    String? competitionId,
  }) async {
    if (codice == null) return;
    try {
      final result = await _sender.sendByCode(
        codice,
        competitionId: competitionId,
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n.parametriMessageCustom41(codice, result.sent.toString()),
          ), // 'Notifica "{codice}" inviata a {sent} dispositivi'
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.parametriMessageCustom42(error.toString())),
        ), // "Errore durante l'invio della notifica: {error}"
      );
    }
  }
}

/// Riga "switch del campo" + "Attivo notifiche" + codici notifica di
/// attivazione / disattivazione. I due codici sono visibili e obbligatori
/// solo con le notifiche attive. Su schermi larghi stanno su una riga,
/// altrimenti in colonna.
class NotificationFlagRow extends StatelessWidget {
  const NotificationFlagRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    required this.notifiche,
    required this.onNotificheChanged,
    required this.openId,
    required this.onOpenChanged,
    required this.closeId,
    required this.onCloseChanged,
    required this.notifications,
    this.enabled = true,
    this.border,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool notifiche;
  final ValueChanged<bool> onNotificheChanged;
  final String? openId;
  final ValueChanged<String?> onOpenChanged;
  final String? closeId;
  final ValueChanged<String?> onCloseChanged;

  /// Elenco della tabella notifications per i lookup.
  final List<NotificationModel> notifications;
  final bool enabled;

  /// Bordo dei lookup (per allinearsi allo stile della pagina).
  final InputBorder? border;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final flagSwitch = SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      value: value,
      onChanged: enabled ? onChanged : null,
    );
    final notificheSwitch = SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(l10n.parametriMessageCustom34), // "Attivo notifiche"
      value: notifiche,
      onChanged: enabled ? onNotificheChanged : null,
    );
    final openLookup = _lookup(
      label: l10n.parametriMessageCustom35, // "Codice notifica attivazione"
      value: openId,
      onChanged: onOpenChanged,
    );
    final closeLookup = _lookup(
      label: l10n.parametriMessageCustom36, // "Codice notifica disattivazione"
      value: closeId,
      onChanged: onCloseChanged,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 900) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: flagSwitch),
              const SizedBox(width: 16),
              Expanded(child: notificheSwitch),
              const SizedBox(width: 16),
              if (notifiche) ...[
                Expanded(child: openLookup),
                const SizedBox(width: 16),
                Expanded(child: closeLookup),
              ] else
                const Spacer(flex: 2),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            flagSwitch,
            notificheSwitch,
            if (notifiche) ...[
              const SizedBox(height: 8),
              openLookup,
              const SizedBox(height: 12),
              closeLookup,
              const SizedBox(height: 8),
            ],
          ],
        );
      },
    );
  }

  Widget _lookup({
    required String label,
    required String? value,
    required ValueChanged<String?> onChanged,
  }) => NotificationLookupField(
    label: label,
    value: value,
    onChanged: enabled ? onChanged : null,
    notifications: notifications,
    border: border,
  );
}

/// Lookup sulla tabella notifications (mostra il codice, tooltip col testo).
/// Obbligatorio: usarlo solo quando le notifiche sono attive.
class NotificationLookupField extends StatelessWidget {
  const NotificationLookupField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.notifications,
    this.border,
  });

  final String label;
  final String? value;

  /// null = campo disabilitato
  final ValueChanged<String?>? onChanged;
  final List<NotificationModel> notifications;
  final InputBorder? border;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // id non più presente nell'elenco: il campo resta vuoto
    final current = notifications.any((n) => n.id == value) ? value : null;
    return DropdownButtonFormField<String>(
      initialValue: current,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, border: border),
      items: notifications
          .map(
            (n) => DropdownMenuItem(
              value: n.id,
              child: Tooltip(
                message: n.notifica,
                child: Text(n.codice, overflow: TextOverflow.ellipsis),
              ),
            ),
          )
          .toList(),
      validator: (v) =>
          v == null ? l10n.parametriMessageCustom10 : null, // "Campo obbligatorio"
      onChanged: onChanged,
    );
  }
}
