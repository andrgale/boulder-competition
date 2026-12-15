import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/ui/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/base_page.dart';
import '../data/member_push_service.dart';

/// Gestionale, menu Notifiche (solo admin): notifica push libera ai soci
/// attivi selezionati, per gli avvisi urgenti (gara annullata, soci da
/// convocare in segreteria, ...).
class NotificationsSendPage extends StatefulWidget {
  const NotificationsSendPage({super.key});

  @override
  State<NotificationsSendPage> createState() => _NotificationsSendPageState();
}

class _NotificationsSendPageState extends State<NotificationsSendPage> {
  static final _dateFormat = DateFormat('dd/MM/yyyy');

  final _service = MemberPushService();
  final _formKey = GlobalKey<FormState>();
  final _textItCtrl = TextEditingController();
  final _textEnCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();

  List<PushMemberCandidate> _members = [];
  final Set<String> _selected = <String>{};
  bool _loading = true;
  bool _sending = false;
  String? _loadError;

  AppLocalizations get l10n => AppLocalizations.of(context)!;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _textItCtrl.dispose();
    _textEnCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Dati e selezione
  // ---------------------------------------------------------------------------

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final members = await _service.getActiveMembers();
      if (!mounted) return;
      setState(() {
        _members = members;
        _selected.retainAll(members.map((m) => m.id).toSet());
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = '${l10n.sociMessageCustom21}: $error';
        _loading = false;
      });
    }
  }

  List<PushMemberCandidate> get _visible {
    final query = _searchCtrl.text.trim().toLowerCase();
    if (query.isEmpty) return _members;
    return _members
        .where(
          (m) =>
              m.cognome.toLowerCase().contains(query) ||
              m.nome.toLowerCase().contains(query),
        )
        .toList();
  }

  bool get _allVisibleSelected {
    final visible = _visible;
    return visible.isNotEmpty && visible.every((m) => _selected.contains(m.id));
  }

  void _toggleAll() {
    setState(() {
      final ids = _visible.map((m) => m.id);
      if (_allVisibleSelected) {
        _selected.removeAll(ids);
      } else {
        _selected.addAll(ids);
      }
    });
  }

  void _toggle(PushMemberCandidate member) {
    setState(() {
      if (!_selected.remove(member.id)) _selected.add(member.id);
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------------------------------------------------------------------------
  // Invio: controlli -> anteprima destinatari -> conferma -> invio
  // ---------------------------------------------------------------------------

  Future<void> _send() async {
    final textValid = _formKey.currentState?.validate() ?? false;
    if (_selected.isEmpty) {
      _showMessage(l10n.notifSendMessageCustom4); // almeno un atleta
      return;
    }
    if (!textValid) return;
    FocusScope.of(context).unfocus();

    final profileIds = _members
        .where((m) => _selected.contains(m.id))
        .map((m) => m.id)
        .toList();

    setState(() => _sending = true);
    try {
      final preview = await _service.preview(profileIds);
      if (!mounted) return;

      if (preview.devices == 0) {
        _showMessage(l10n.notifSendMessageCustom7); // nessuno raggiungibile
        return;
      }

      final confirmed = await _confirm(preview);
      if (confirmed != true || !mounted) return;

      final result = await _service.send(
        profileIds: profileIds,
        textIt: _textItCtrl.text,
        textEn: _textEnCtrl.text,
      );
      if (!mounted) return;

      _showMessage(
        result.unreachableProfileIds.isEmpty
            ? l10n.memberAdmNotifMessageCustom15(result.sent.toString())
            : l10n.notifSendMessageCustom9(
                result.sent.toString(),
                result.unreachableProfileIds.length.toString(),
              ),
      );
      _textItCtrl.clear();
      _textEnCtrl.clear();
      setState(_selected.clear);
    } catch (error) {
      if (!mounted) return;
      _showMessage(l10n.parametriMessageCustom42(error.toString()));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<bool?> _confirm(MemberPushResult preview) {
    final byId = {for (final m in _members) m.id: m};
    final unreachable =
        preview.unreachableProfileIds
            .map((id) => byId[id]?.displayName)
            .whereType<String>()
            .toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.notifications_active_outlined),
        title: Text(l10n.memberAdmNotifMessageCustom13), // "Invia notifica"
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.notifSendMessageCustom5(preview.recipients.toString()),
              ),
              if (unreachable.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.notifSendMessageCustom6(unreachable.length.toString()),
                  style: Theme.of(dialogContext).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final name in unreachable)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              Icon(
                                Icons.phonelink_off,
                                size: 16,
                                color: Theme.of(
                                  dialogContext,
                                ).colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Expanded(child: Text(name)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.send),
            label: Text(l10n.memberAdmNotifMessageCustom13),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  Widget _sendButton() => FilledButton.icon(
    style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
    onPressed: _sending || _loading ? null : _send,
    icon: _sending
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.send),
    label: Text(l10n.memberAdmNotifMessageCustom13), // "Invia notifica"
  );

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required String languageCode,
    String? helper,
    FormFieldValidator<String>? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_sending,
      minLines: 3,
      maxLines: 5,
      maxLength: MemberPushService.maxTextLength,
      keyboardType: TextInputType.multiline,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 3,
        alignLabelWithHint: true,
        border: const OutlineInputBorder(),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            languageCode,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
      validator: validator,
    );
  }

  Widget _buildTexts(Responsive screen) {
    final it = _textField(
      controller: _textItCtrl,
      label: l10n.memberAdmNotifMessageCustom9, // testo italiano
      languageCode: 'IT',
      validator: (value) =>
          (value?.trim().length ?? 0) < MemberPushService.minTextLength
          ? l10n.notifSendMessageCustom3(
              MemberPushService.minTextLength.toString(),
            )
          : null,
    );
    final en = _textField(
      controller: _textEnCtrl,
      label: l10n.memberAdmNotifMessageCustom10, // testo inglese (facolt.)
      languageCode: 'EN',
      helper: l10n.memberAdmNotifMessageCustom11,
    );

    if (screen.isMobile) {
      return Column(children: [it, const SizedBox(height: 12), en]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: it),
        const SizedBox(width: 16),
        Expanded(child: en),
      ],
    );
  }

  Widget _buildMemberList() {
    if (_loading) return const Center(child: CircularProgressIndicator());

    if (_loadError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_loadError!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.registrationBatchMessageCustom23), // Riprova
            ),
          ],
        ),
      );
    }

    if (_members.isEmpty) {
      return Center(child: Text(l10n.notifSendMessageCustom8));
    }

    final theme = Theme.of(context);
    final visible = _visible;
    final allSelected = _allVisibleSelected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchCtrl,
          decoration: InputDecoration(
            hintText: l10n.registrationBatchMessageCustom3, // cerca
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            TextButton.icon(
              onPressed: visible.isEmpty || _sending ? null : _toggleAll,
              icon: Icon(allSelected ? Icons.deselect : Icons.select_all),
              label: Text(
                allSelected
                    ? l10n.sociMessageCustom185 // Deseleziona tutti
                    : l10n.sociMessageCustom184, // Seleziona tutti
              ),
            ),
            const Spacer(),
            Text(
              l10n.registrationBatchMessageCustom5(
                _selected.length.toString(),
                _members.length.toString(),
              ),
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ListView.separated(
              itemCount: visible.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, index) {
                final member = visible[index];
                final birth = member.dataNascita;
                return CheckboxListTile(
                  dense: true,
                  value: _selected.contains(member.id),
                  onChanged: _sending ? null : (_) => _toggle(member),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Row(
                    children: [
                      Expanded(flex: 3, child: Text(member.cognome)),
                      Expanded(flex: 3, child: Text(member.nome)),
                      Expanded(
                        flex: 2,
                        child: Text(
                          birth == null ? '' : _dateFormat.format(birth),
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = Responsive.of(context);
    final theme = Theme.of(context);

    return BasePage(
      title: l10n.notifSendMessageCustom1,
      actions: [_sendButton()],
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.notifSendMessageCustom2,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildTexts(screen),
            const SizedBox(height: 16),
            Expanded(child: _buildMemberList()),
          ],
        ),
      ),
    );
  }
}
