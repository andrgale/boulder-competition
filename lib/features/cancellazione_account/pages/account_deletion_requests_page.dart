import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/app_snackbar.dart';
import '../../../shared/widgets/base_page.dart';
import '../data/account_deletion_service.dart';

/// Colore delle richieste di cancellazione (pagina e campanella), diverso dal
/// rosso del badge delle altre segnalazioni.
const Color kAccountDeletionColor = Colors.deepPurple;

enum _Filter { open, done, all }

/// Gestionale, Sicurezza › Richieste di cancellazione: elenco delle richieste
/// dei soci. L'amministratore cancella l'utente a mano (Sicurezza › Utenti)
/// e poi segna la richiesta come evasa: da quel momento sparisce dalla
/// campanella.
class AccountDeletionRequestsPage extends StatefulWidget {
  const AccountDeletionRequestsPage({super.key});

  @override
  State<AccountDeletionRequestsPage> createState() =>
      _AccountDeletionRequestsPageState();
}

class _AccountDeletionRequestsPageState
    extends State<AccountDeletionRequestsPage> {
  final _service = AccountDeletionService();
  RealtimeChannel? _channel;
  List<AccountDeletionRequest> _requests = [];
  bool _loading = true;
  _Filter _filter = _Filter.open;

  AppLocalizations get l10n => AppLocalizations.of(context)!;

  @override
  void initState() {
    super.initState();
    _load();
    try {
      _channel = _service.subscribe(() {
        if (mounted) _load();
      });
    } catch (error) {
      debugPrint('Realtime richieste di cancellazione non disponibile: $error');
    }
  }

  @override
  void dispose() {
    final channel = _channel;
    if (channel != null) unawaited(_service.unsubscribe(channel));
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await _service.fetch();
      if (!mounted) return;
      setState(() {
        _requests = data;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppSnackbar.error(context, l10n.deleteAccountMessageCustom37(error));
    }
  }

  List<AccountDeletionRequest> get _visible => switch (_filter) {
    _Filter.open => _requests.where((r) => r.isOpen).toList(),
    _Filter.done => _requests.where((r) => !r.isOpen).toList(),
    _Filter.all => _requests,
  };

  Future<void> _openProfileDelete(AccountDeletionRequest r) async {
    await context.push(
      '/security/profiles/delete',
      extra: {
        'id': r.profileId,
        'nome': r.nome ?? '',
        'cognome': r.cognome ?? '',
        'email': r.email ?? '',
      },
    );
    AccountDeletionService.notifyChanged();
    if (mounted) await _load();
  }

  Future<void> _openMember(AccountDeletionRequest r) =>
      context.push('/security/profiles');

  Future<void> _markDone(AccountDeletionRequest r) async {
    final noteController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteAccountMessageCustom32),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.deleteAccountMessageCustom33),
            const SizedBox(height: 16),
            TextField(
              controller: noteController,
              maxLines: 3,
              minLines: 1,
              decoration: InputDecoration(
                labelText: l10n.deleteAccountMessageCustom34,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(MaterialLocalizations.of(dialogContext).cancelButtonLabel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: kAccountDeletionColor,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.deleteAccountMessageCustom32),
          ),
        ],
      ),
    );
    final note = noteController.text;
    noteController.dispose();
    if (confirmed != true || !mounted) return;
    try {
      await _service.markDone(r.id, note: note);
      if (!mounted) return;
      AppSnackbar.success(context, l10n.deleteAccountMessageCustom36);
      await _load();
    } catch (error) {
      if (!mounted) return;
      AppSnackbar.error(context, l10n.deleteAccountMessageCustom37(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return BasePage(
      showBackButton: true,
      backRoute: '/security',
      title: l10n.deleteAccountMessageCustom21,
      subtitle: l10n.deleteAccountMessageCustom22,
      loading: _loading,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<_Filter>(
            segments: [
              ButtonSegment(
                value: _Filter.open,
                label: Text(l10n.deleteAccountMessageCustom23),
                icon: const Icon(Icons.pending_actions_outlined),
              ),
              ButtonSegment(
                value: _Filter.done,
                label: Text(l10n.deleteAccountMessageCustom24),
                icon: const Icon(Icons.task_alt),
              ),
              ButtonSegment(
                value: _Filter.all,
                label: Text(l10n.deleteAccountMessageCustom25),
              ),
            ],
            selected: {_filter},
            onSelectionChanged: (s) => setState(() => _filter = s.first),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: visible.isEmpty
                ? Center(
                    child: Text(
                      l10n.deleteAccountMessageCustom26,
                      style: const TextStyle(color: Colors.grey),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      itemCount: visible.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) => _RequestCard(
                        request: visible[i],
                        onDeleteUser: _openProfileDelete,
                        onOpenMember: _openMember,
                        onMarkDone: _markDone,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.request,
    required this.onDeleteUser,
    required this.onOpenMember,
    required this.onMarkDone,
  });

  final AccountDeletionRequest request;
  final Future<void> Function(AccountDeletionRequest) onDeleteUser;
  final Future<void> Function(AccountDeletionRequest) onOpenMember;
  final Future<void> Function(AccountDeletionRequest) onMarkDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final fmt = DateFormat('dd/MM/yyyy HH:mm');
    final r = request;
    final name = r.fullName.isEmpty ? (r.email ?? '—') : r.fullName;
    final color = r.isOpen ? kAccountDeletionColor : Colors.grey;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: r.isOpen ? 0.6 : 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.12),
                  child: Icon(Icons.person_remove_outlined, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (r.email != null) Text(r.email!),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l10n.deleteAccountMessageCustom27(fmt.format(r.createdAt))),
            if (!r.isOpen && r.evasaAt != null)
              Text(l10n.deleteAccountMessageCustom28(fmt.format(r.evasaAt!))),
            if ((r.motivo ?? '').isNotEmpty)
              Text(l10n.deleteAccountMessageCustom29(r.motivo!)),
            if ((r.noteAdmin ?? '').isNotEmpty)
              Text(
                r.noteAdmin!,
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
            if (r.profileId == null)
              Text(
                l10n.deleteAccountMessageCustom40,
                style: const TextStyle(color: Colors.grey),
              ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                if (r.profileId != null)
                  TextButton.icon(
                    onPressed: () => onOpenMember(r),
                    icon: const Icon(Icons.manage_accounts_outlined),
                    label: Text(l10n.deleteAccountMessageCustom31),
                  ),
                if (r.isOpen && r.profileId != null)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                    ),
                    onPressed: () => onDeleteUser(r),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(l10n.deleteAccountMessageCustom30),
                  ),
                if (r.isOpen)
                  FilledButton.tonalIcon(
                    onPressed: () => onMarkDone(r),
                    icon: const Icon(Icons.task_alt),
                    label: Text(l10n.deleteAccountMessageCustom32),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
