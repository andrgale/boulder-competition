import 'package:flutter/material.dart';

import '../../../shared/widgets/base_page.dart';
import '../../../shared/app_snackbar.dart';
import '../data/notification_service.dart';
import '../models/notification_model.dart';
import 'package:boulder_competition/l10n/app_localizations.dart';

class NotificationFormPage extends StatefulWidget {
  final NotificationModel? notification; // null = nuova notifica

  const NotificationFormPage({super.key, this.notification});

  @override
  State<NotificationFormPage> createState() => _NotificationFormPageState();
}

class _NotificationFormPageState extends State<NotificationFormPage> {
  final service = NotificationService();
  final formKey = GlobalKey<FormState>();

  final codiceController = TextEditingController();
  final notificaController = TextEditingController();

  AppLocalizations get l10n => AppLocalizations.of(context)!;

  bool saving = false;

  bool get isEdit => widget.notification != null;

  @override
  void initState() {
    super.initState();
    if (isEdit) {
      codiceController.text = widget.notification!.codice;
      notificaController.text = widget.notification!.notifica;
    }
  }

  @override
  void dispose() {
    codiceController.dispose();
    notificaController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => saving = true);

    try {
      if (isEdit) {
        await service.updateNotification(
          id: widget.notification!.id,
          codice: codiceController.text,
          notifica: notificaController.text,
        );
      } else {
        await service.createNotification(
          codice: codiceController.text,
          notifica: notificaController.text,
        );
      }

      if (!mounted) return;
      AppSnackbar.success(
        context,
        isEdit
            ? l10n.notificheMessageCustom14 // 'Notifica aggiornata'
            : l10n.notificheMessageCustom15, // 'Notifica creata'
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      // errore tipico: violazione unique (codice)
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
          ? l10n.notificheMessageCustom8
          : l10n.notificheMessageCustom4, // 'Modifica Notifica' / 'Nuova Notifica'
      subtitle: l10n.notificheMessageCustom9, // 'Configurazione testo della notifica'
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
                  // ── Codice ─────────────────────────────
                  TextFormField(
                    controller: codiceController,
                    decoration: InputDecoration(
                      labelText: l10n.notificheMessageCustom10, // 'Codice'
                      hintText: l10n.notificheMessageCustom11, // 'Es. EVENTO_NUOVO'
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return l10n
                            .administrationMessaggeCustom43; // 'Campo obbligatorio'
                      }
                      if (v.trim().contains(RegExp(r'\s'))) {
                        return l10n
                            .notificheMessageCustom12; // 'Il codice non può contenere spazi'
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),

                  // ── Testo notifica ─────────────────────
                  TextFormField(
                    controller: notificaController,
                    minLines: 3,
                    maxLines: 8,
                    keyboardType: TextInputType.multiline,
                    decoration: InputDecoration(
                      labelText: l10n.notificheMessageCustom13, // 'Testo notifica'
                      alignLabelWithHint: true,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? l10n
                              .administrationMessaggeCustom43 // 'Campo obbligatorio'
                        : null,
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
