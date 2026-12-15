import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/base_page.dart';
import '../../../shared/dialogs/app_confirm_dialog.dart';
import '../../../shared/app_snackbar.dart';
import '../data/notification_service.dart';
import '../models/notification_model.dart';
import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:boulder_competition/core/ui/app_theme.dart';

class NotificationListPage extends StatefulWidget {
  const NotificationListPage({super.key});

  @override
  State<NotificationListPage> createState() => _NotificationListPageState();
}

class _NotificationListPageState extends State<NotificationListPage> {
  final service = NotificationService();

  // controller condiviso tra Scrollbar e ListView
  final _scrollController = ScrollController();

  List<NotificationModel> notifications = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadNotifications();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> loadNotifications() async {
    try {
      final data = await service.getNotifications();
      if (!mounted) return;
      setState(() {
        notifications = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      AppSnackbar.error(
        context,
        AppLocalizations.of(
          context,
        )!.administrationMessaggeCustom27(e.toString()),
      ); // 'Errore: $e'
    }
  }

  Future<void> deleteNotification(NotificationModel n) async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await AppConfirmDialog.showDelete(
      context: context,
      title: l10n.notificheMessageCustom5, // 'Elimina notifica'
      message: l10n.notificheMessageCustom6(
        n.codice,
      ), // 'Vuoi eliminare "{codice}"?\nLe traduzioni verranno eliminate a cascata.'
    );
    if (!confirm || !mounted) return;

    try {
      await service.deleteNotification(n.id);
      if (!mounted) return;
      AppSnackbar.success(
        context,
        l10n.notificheMessageCustom7,
      ); // 'Notifica eliminata'
      await loadNotifications();
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.error(
        context,
        l10n.administrationMessaggeCustom27(e.toString()),
      ); // 'Errore: $e'
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BasePage(
      showBackButton: true,
      backRoute: '/security',
      title: l10n.notificheMessageCustom1, // 'Notifiche'
      subtitle: l10n.notificheMessageCustom2, // 'Testi parametrizzati delle notifiche'
      loading: loading,
      empty: !loading && notifications.isEmpty,
      emptyMessage: l10n.notificheMessageCustom3, // 'Nessuna notifica configurata'
      actions: [
        FilledButton.icon(
          onPressed: () async {
            await context.push('/security/notifiche/new');
            await loadNotifications();
          },
          icon: const Icon(Icons.add),
          label: Text(l10n.notificheMessageCustom4), // 'Nuova Notifica'
        ),
      ],
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: context.softBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: Scrollbar(
          controller: _scrollController,
          thumbVisibility: true,
          child: ListView(
            controller: _scrollController,
            children: notifications
                .map(
                  (n) => _NotificationTile(
                    notification: n,
                    onEdit: () async {
                      await context.push('/security/notifiche/edit', extra: n);
                      await loadNotifications();
                    },
                    onDelete: () => deleteNotification(n),
                    onTranslations: () async {
                      await context.push(
                        '/security/notifiche-translation',
                        extra: n,
                      );
                      await loadNotifications();
                    },
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// NOTIFICATION TILE
// ──────────────────────────────────────────────────────────────

class _NotificationTile extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onTranslations;

  const _NotificationTile({
    required this.notification,
    required this.onEdit,
    required this.onDelete,
    required this.onTranslations,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.softBorder)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.only(left: 20, right: 8),
        leading: Icon(
          Icons.notifications_outlined,
          color: Colors.amber.shade800,
        ),
        title: Text(
          notification.codice,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          notification.notifica,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: l10n.administrationMessaggeCustom29, // 'Traduzioni'
              icon: const Icon(Icons.translate),
              onPressed: onTranslations,
            ),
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
