import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/base_page.dart';
import '../../../shared/dialogs/app_confirm_dialog.dart';
import '../../../shared/app_snackbar.dart';
import '../data/notification_translation_service.dart';
import '../models/notification_model.dart';
import '../models/notification_translation_model.dart';
import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:boulder_competition/core/ui/app_theme.dart';

class NotificationTranslationsListPage extends StatefulWidget {
  final NotificationModel notification;

  const NotificationTranslationsListPage({
    super.key,
    required this.notification,
  });

  @override
  State<NotificationTranslationsListPage> createState() =>
      _NotificationTranslationsListPageState();
}

class _NotificationTranslationsListPageState
    extends State<NotificationTranslationsListPage> {
  final service = NotificationTranslationService();

  List<NotificationTranslationModel> translations = [];
  bool loading = true;
  AppLocalizations get l10n => AppLocalizations.of(context)!;

  @override
  void initState() {
    super.initState();
    loadTranslations();
  }

  Future<void> loadTranslations() async {
    try {
      final data = await service.getTranslations(widget.notification.id);
      if (!mounted) return;
      setState(() {
        translations = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      AppSnackbar.error(
        context,
        l10n.administrationMessaggeCustom27(e.toString()),
      ); // 'Errore: $e'
    }
  }

  Future<void> deleteTranslation(NotificationTranslationModel t) async {
    final confirm = await AppConfirmDialog.showDelete(
      context: context,
      title: l10n.administrationMessaggeCustom68, // 'Elimina traduzione'
      message: l10n.administrationMessaggeCustom69(
        t.locale,
        t.notifiche,
      ), // 'Vuoi eliminare la traduzione "{locale}" ("{label}")?'
    );
    if (!confirm || !mounted) return;

    try {
      await service.deleteTranslation(t.id);
      if (!mounted) return;
      AppSnackbar.success(
        context,
        l10n.administrationMessaggeCustom70,
      ); // 'Traduzione eliminata'
      await loadTranslations();
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.error(
        context,
        l10n.administrationMessaggeCustom27(e.toString()),
      ); // 'Errore: $e'
    }
  }

  // lingue non ancora tradotte, per abilitare/disabilitare "Nuova traduzione"
  List<String> get _availableLocales {
    final used = translations.map((t) => t.locale).toSet();
    return NotificationTranslationService.supportedLocales
        .where((l) => !used.contains(l))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final canAdd = _availableLocales.isNotEmpty;

    return BasePage(
      showBackButton: true,
      title: l10n.notificheMessageCustom16, // 'Traduzioni notifica'
      subtitle: widget.notification.codice,
      loading: loading,
      empty: !loading && translations.isEmpty,
      emptyMessage: l10n
          .notificheMessageCustom17, // 'Nessuna traduzione configurata (viene usato il testo predefinito)'
      actions: [
        FilledButton.icon(
          onPressed: canAdd
              ? () async {
                  await context.push(
                    '/security/notifiche-translation/new',
                    extra: widget.notification,
                  );
                  await loadTranslations();
                }
              : null,
          icon: const Icon(Icons.add),
          label: Text(
            l10n.administrationMessaggeCustom62,
          ), // 'Nuova Traduzione'
        ),
      ],
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: context.softBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListView(
          children: [
            // riga informativa con il testo di default (fallback)
            Container(
              width: double.infinity,
              color: context.pageBackground(const Color(0xFFF6F8FB)),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 18, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.notificheMessageCustom18(
                        widget.notification.notifica,
                      ), // 'Testo predefinito (fallback): "{notifica}"'
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ...translations.map(
              (t) => _TranslationTile(
                translation: t,
                onEdit: () async {
                  await context.push(
                    '/security/notifiche-translation/edit',
                    extra: {
                      'notification': widget.notification,
                      'translation': t,
                    },
                  );
                  await loadTranslations();
                },
                onDelete: () => deleteTranslation(t),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TranslationTile extends StatelessWidget {
  final NotificationTranslationModel translation;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TranslationTile({
    required this.translation,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.softBorder)),
      ),
      child: ListTile(
        leading: CircleAvatar(
          radius: 16,
          backgroundColor: context.tint(Colors.blue),
          child: Text(
            translation.locale.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.blue.shade700,
            ),
          ),
        ),
        title: Text(translation.notifiche),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: l10n.administrationMessaggeCustom31, // 'Modifica'
              icon: const Icon(Icons.edit),
              onPressed: onEdit,
            ),
            IconButton(
              tooltip: l10n.administrationMessaggeCustom32, // 'Elimina'
              icon: const Icon(Icons.delete),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
