import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/permission_service.dart';
import '../../features/cancellazione_account/data/account_deletion_service.dart';
import '../../features/cancellazione_account/pages/account_deletion_requests_page.dart'
    show kAccountDeletionColor;
import '../../features/notifiche/data/admin_alert_service.dart';
import '../../features/competitions/data/competition_service.dart';
import '../../l10n/app_localizations.dart';

/// Campanella della barra in alto del gestionale: segnalazioni dei nuovi
/// atleti registrati dall'app e delle iscrizioni alle gare fatte dagli
/// atleti dall'app. Ogni segnalazione resta
/// finché l'amministratore non la clicca; il clic apre la pagina del
/// gestionale che riguarda la segnalazione.
///
/// Le richieste di cancellazione dell'account hanno un colore dedicato
/// ([kAccountDeletionColor]) e restano finché un amministratore non le segna
/// come evase nella pagina Sicurezza › Richieste di cancellazione: il clic
/// apre quella pagina ma non le toglie.
class AdminAlertsBell extends StatefulWidget {
  const AdminAlertsBell({super.key});

  @override
  State<AdminAlertsBell> createState() => _AdminAlertsBellState();
}

class _AdminAlertsBellState extends State<AdminAlertsBell> {
  final _service = AdminAlertService();
  final _deletionService = AccountDeletionService();
  RealtimeChannel? _channel;
  RealtimeChannel? _deletionChannel;
  List<AccountDeletionRequest> _requests = [];
  Timer? _timer;
  bool _allowed = false;
  List<AdminAlert> _alerts = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    bool allowed;
    try {
      allowed = await PermissionService.hasPermission('notifiche.admin.read');
    } catch (_) {
      allowed = false;
    }
    if (!mounted || !allowed) return;
    setState(() => _allowed = true);
    AccountDeletionService.changes.addListener(_onDeletionChanged);
    await _reload();
    if (!mounted) return;
    try {
      _channel = _service.subscribe(() {
        if (mounted) _reload();
      });
    } catch (error) {
      debugPrint('Realtime segnalazioni non disponibile: $error');
    }
    try {
      _deletionChannel = _deletionService.subscribe(() {
        if (mounted) _reload();
      });
    } catch (error) {
      debugPrint('Realtime richieste di cancellazione non disponibile: $error');
    }
    // Rete di sicurezza se il realtime cade o non arriva.
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _reload());
  }

  void _onDeletionChanged() {
    if (mounted) _reload();
  }

  @override
  void dispose() {
    _timer?.cancel();
    AccountDeletionService.changes.removeListener(_onDeletionChanged);
    final channel = _channel;
    if (channel != null) unawaited(_service.unsubscribe(channel));
    final deletionChannel = _deletionChannel;
    if (deletionChannel != null) {
      unawaited(_deletionService.unsubscribe(deletionChannel));
    }
    super.dispose();
  }

  Future<void> _reload() async {
    // Le richieste di cancellazione si caricano a parte: un errore lì (es.
    // migrazione non ancora applicata) non deve nascondere le segnalazioni.
    try {
      final requests = await _deletionService.fetchOpen();
      if (mounted) setState(() => _requests = requests);
    } catch (error) {
      debugPrint('Richieste di cancellazione non caricate: $error');
    }
    try {
      final alerts = await _service.fetchUnread();
      if (!mounted) return;
      setState(() {
        _alerts = alerts;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    }
  }

  Future<void> _open() async {
    if (!_allowed) return;
    unawaited(_reload());
    final selected = await showDialog<Object>(
      context: context,
      barrierColor: Colors.black12,
      builder: (dialogContext) => _AlertsPanel(
        alerts: () => _alerts,
        requests: () => _requests,
        error: () => _error,
        onReload: _reload,
        onMarkAll: () async {
          await _service.markAllRead();
          await _reload();
        },
      ),
    );
    if (selected == null || !mounted) return;

    // Richiesta di cancellazione: resta finché non viene evasa.
    if (selected is AccountDeletionRequest) {
      await GoRouter.of(context).push('/security/cancellazioni');
      if (mounted) unawaited(_reload());
      return;
    }
    if (selected is! AdminAlert) return;

    // Il clic toglie la segnalazione per questo amministratore.
    setState(() => _alerts.removeWhere((a) => a.id == selected.id));
    unawaited(
      _service.markRead(selected.id).catchError((Object e) {
        debugPrint('Segnalazione non segnata come letta: $e');
      }),
    );
    await _navigate(selected);
  }

  Future<void> _navigate(AdminAlert alert) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      switch (alert.type) {
        case AdminAlertType.competitionRegistration:
          final competitionId = alert.detail('competition_id');
          final competition = competitionId == null
              ? null
              : await CompetitionService().getCompetitionById(competitionId);
          if (competition == null) {
            await router.push('/competitions');
          } else {
            await router.push(
              '/competitions/${competition.id}/registrations',
              extra: competition,
            );
          }
        case AdminAlertType.newAthlete:
        case null:
          await router.push('/security/profiles');
      }
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.adminAlertMessageCustom5(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final count = _alerts.length + _requests.length;
    return IconButton(
      tooltip: l10n.adminAlertMessageCustom1,
      onPressed: _allowed ? _open : null,
      icon: Badge(
        isLabelVisible: count > 0,
        // Con richieste di cancellazione aperte il badge prende il loro
        // colore, così si distingue dalle normali segnalazioni (rosse).
        backgroundColor: _requests.isEmpty ? null : kAccountDeletionColor,
        label: Text(count > 99 ? '99+' : '$count'),
        child: Icon(
          count > 0 ? Icons.notifications_active : Icons.notifications_none,
        ),
      ),
    );
  }
}

/// Pannello in alto a destra con una riga per segnalazione.
class _AlertsPanel extends StatefulWidget {
  const _AlertsPanel({
    required this.alerts,
    required this.requests,
    required this.error,
    required this.onReload,
    required this.onMarkAll,
  });

  final List<AdminAlert> Function() alerts;
  final List<AccountDeletionRequest> Function() requests;
  final String? Function() error;
  final Future<void> Function() onReload;
  final Future<void> Function() onMarkAll;

  @override
  State<_AlertsPanel> createState() => _AlertsPanelState();
}

class _AlertsPanelState extends State<_AlertsPanel> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    await widget.onReload();
    if (mounted) setState(() {});
  }

  Future<void> _markAll() async {
    setState(() => _busy = true);
    try {
      await widget.onMarkAll();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final alerts = widget.alerts();
    final requests = widget.requests();
    final error = widget.error();
    final size = MediaQuery.sizeOf(context);

    return Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: const EdgeInsets.only(top: 64, right: 16, left: 16),
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(16),
          color: theme.colorScheme.surface,
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 460,
              maxHeight: size.height * 0.75,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${l10n.adminAlertMessageCustom1} (${alerts.length + requests.length})',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (alerts.isNotEmpty)
                        TextButton.icon(
                          onPressed: _busy ? null : _markAll,
                          icon: const Icon(Icons.done_all, size: 18),
                          label: Text(l10n.adminAlertMessageCustom3),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      l10n.adminAlertMessageCustom4(error),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                if (alerts.isEmpty && requests.isEmpty && error == null)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.adminAlertMessageCustom2,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.grey),
                    ),
                  )
                else
                  Flexible(
                    // Prima le richieste di cancellazione (colore dedicato),
                    // poi le segnalazioni normali.
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: requests.length + alerts.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        if (i < requests.length) {
                          return _DeletionRequestTile(
                            request: requests[i],
                            onTap: () => Navigator.pop(context, requests[i]),
                          );
                        }
                        final alert = alerts[i - requests.length];
                        return _AlertTile(
                          alert: alert,
                          onTap: () => Navigator.pop(context, alert),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Riga della campanella per una richiesta di cancellazione dell'account.
class _DeletionRequestTile extends StatelessWidget {
  const _DeletionRequestTile({required this.request, required this.onTap});

  final AccountDeletionRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r = request;
    final name = r.fullName.isEmpty ? (r.email ?? '—') : r.fullName;
    final socio = name;
    final when = DateFormat('dd/MM/yyyy HH:mm').format(r.createdAt);

    return Material(
      color: kAccountDeletionColor.withValues(alpha: 0.08),
      child: ListTile(
        onTap: onTap,
        isThreeLine: true,
        leading: const CircleAvatar(
          backgroundColor: kAccountDeletionColor,
          child: Icon(Icons.person_remove_outlined, color: Colors.white),
        ),
        title: Text(
          l10n.deleteAccountMessageCustom38,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: kAccountDeletionColor,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(l10n.deleteAccountMessageCustom39(socio)),
            const SizedBox(height: 4),
            Text(when, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        trailing: const Icon(Icons.chevron_right, color: kAccountDeletionColor),
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({required this.alert, required this.onTap});

  final AdminAlert alert;
  final VoidCallback onTap;

  static IconData _icon(AdminAlertType? type) => switch (type) {
    AdminAlertType.competitionRegistration => Icons.emoji_events_outlined,
    AdminAlertType.newAthlete => Icons.person_add_alt_1_outlined,
    null => Icons.notifications_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final when = DateFormat('dd/MM/yyyy HH:mm').format(alert.createdAt);
    final texts = AdminAlertTexts(l10n, locale);

    return ListTile(
      onTap: onTap,
      isThreeLine: true,
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.primaryContainer,
        child: Icon(_icon(alert.type), color: theme.colorScheme.primary),
      ),
      title: Text(
        texts.title(alert),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text(texts.body(alert)),
          const SizedBox(height: 4),
          Text(when, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
    );
  }
}

/// Titolo e testo descrittivo di una segnalazione.
class AdminAlertTexts {
  AdminAlertTexts(this.l10n, this.locale);

  final AppLocalizations l10n;
  // ignore: unused_field
  final String locale;

  static const _missing = '—';

  String _date(AdminAlert a, String key) {
    final d = a.detailDate(key);
    return d == null ? _missing : DateFormat('dd/MM/yyyy').format(d);
  }

  String _text(AdminAlert a, String key) => a.detail(key) ?? _missing;

  String title(AdminAlert a) => switch (a.type) {
    AdminAlertType.competitionRegistration =>
      a.action == AdminAlertAction.delete
          ? l10n.adminAlertBoulderRegistrationDeletedTitle
          : l10n.adminAlertBoulderRegistrationTitle,
    AdminAlertType.newAthlete => l10n.adminAlertBoulderNewAthleteTitle,
    null => l10n.adminAlertMessageCustom26,
  };

  String body(AdminAlert a) {
    final athlete = a.athleteName.isEmpty ? _missing : a.athleteName;
    switch (a.type) {
      case AdminAlertType.competitionRegistration:
        final race = _text(a, 'descrizione');
        final date = _date(a, 'dt_gara');
        final category = _text(a, 'categoria');
        return a.action == AdminAlertAction.delete
            ? l10n.adminAlertBoulderRegistrationDeletedBody(athlete, race, date)
            : l10n.adminAlertBoulderRegistrationBody(
                athlete,
                race,
                date,
                category,
              );
      case AdminAlertType.newAthlete:
        return l10n.adminAlertBoulderNewAthleteBody(
          athlete,
          _text(a, 'email'),
        );
      case null:
        return l10n.adminAlertMessageCustom24(athlete);
    }
  }
}
