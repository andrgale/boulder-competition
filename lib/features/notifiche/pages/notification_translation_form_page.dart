import 'package:flutter/material.dart';

import '../../../shared/widgets/base_page.dart';
import '../../../shared/app_snackbar.dart';
import '../data/notification_translation_service.dart';
import '../models/notification_model.dart';
import '../models/notification_translation_model.dart';
import 'package:boulder_competition/l10n/app_localizations.dart';

class NotificationTranslationFormPage extends StatefulWidget {
  final NotificationModel notification;
  final NotificationTranslationModel? translation; // null = nuova traduzione

  const NotificationTranslationFormPage({
    super.key,
    required this.notification,
    this.translation,
  });

  @override
  State<NotificationTranslationFormPage> createState() =>
      _NotificationTranslationFormPageState();
}

class _NotificationTranslationFormPageState
    extends State<NotificationTranslationFormPage> {
  final service = NotificationTranslationService();
  final formKey = GlobalKey<FormState>();
  final testoController = TextEditingController();

  AppLocalizations get l10n => AppLocalizations.of(context)!;

  String? locale;
  bool saving = false;

  bool get isEdit => widget.translation != null;

  @override
  void initState() {
    super.initState();
    if (isEdit) {
      locale = widget.translation!.locale;
      testoController.text = widget.translation!.notifiche;
    }
  }

  @override
  void dispose() {
    testoController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    if (locale == null) return;

    setState(() => saving = true);

    try {
      if (isEdit) {
        await service.updateTranslation(
          id: widget.translation!.id,
          locale: locale!,
          notifiche: testoController.text,
        );
      } else {
        await service.createTranslation(
          notificheId: widget.notification.id,
          locale: locale!,
          notifiche: testoController.text,
        );
      }

      if (!mounted) return;
      AppSnackbar.success(
        context,
        isEdit
            ? l10n.administrationMessaggeCustom59 // 'Traduzione aggiornata'
            : l10n.administrationMessaggeCustom60, // 'Traduzione creata'
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      // errore tipico: violazione unique (notifiche_id, locale)
      AppSnackbar.error(
        context,
        l10n.administrationMessaggeCustom27(e.toString()),
      ); // 'Errore: $e'
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BasePage(
      showBackButton: true,
      title: isEdit
          ? l10n.administrationMessaggeCustom61
          : l10n.administrationMessaggeCustom62, // 'Modifica Traduzione' / 'Nuova Traduzione'
      subtitle: widget.notification.codice,
      actions: [
        FilledButton.icon(
          onPressed: saving ? null : save,
          icon: saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save),
          label: Text(
            saving
                ? l10n.administrationMessaggeCustom40
                : l10n.administrationMessaggeCustom41,
          ), // 'Salvataggio...' / 'Salva'
        ),
      ],
      child: SizedBox(
        width: double.infinity,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Form(
              key: formKey,
              child: ListView(
                children: [
                  // ── Lingua ─────────────────────────────
                  DropdownButtonFormField<String>(
                    initialValue: locale,
                    decoration: InputDecoration(
                      labelText: l10n.administrationMessaggeCustom64,
                    ), // 'Lingua'
                    items: NotificationTranslationService.supportedLocales
                        .map(
                          (l) => DropdownMenuItem(
                            value: l,
                            child: Text(l.toUpperCase()),
                          ),
                        )
                        .toList(),
                    validator: (v) => v == null
                        ? l10n.administrationMessaggeCustom65
                        : null, // 'Seleziona una lingua'
                    onChanged: isEdit
                        ? null // lingua non modificabile in edit, per evitare
                        // conflitti con unique(notifiche_id, locale)
                        : (val) => setState(() => locale = val),
                  ),
                  const SizedBox(height: 24),

                  // ── Testo tradotto ─────────────────────
                  TextFormField(
                    controller: testoController,
                    minLines: 3,
                    maxLines: 8,
                    keyboardType: TextInputType.multiline,
                    decoration: InputDecoration(
                      labelText: l10n.notificheMessageCustom19, // 'Testo tradotto'
                      alignLabelWithHint: true,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? l10n
                              .administrationMessaggeCustom43 // 'Campo obbligatorio'
                        : null,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.notificheMessageCustom20(
                      widget.notification.notifica,
                    ), // 'Se non inserisci la traduzione per questa lingua, verrà usato il testo predefinito: "{notifica}"'
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
