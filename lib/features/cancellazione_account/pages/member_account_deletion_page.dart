import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/push_notification_service.dart';
import '../../../l10n/app_localizations.dart';
import '../data/account_deletion_service.dart';

/// App soci: spiegazione e conferma (con password) della richiesta di
/// cancellazione dell'account. La richiesta arriva agli amministratori
/// (campanella del gestionale); la cancellazione la fanno loro a mano.
class MemberAccountDeletionPage extends StatefulWidget {
  const MemberAccountDeletionPage({super.key});

  @override
  State<MemberAccountDeletionPage> createState() =>
      _MemberAccountDeletionPageState();
}

class _MemberAccountDeletionPageState extends State<MemberAccountDeletionPage> {
  final _service = AccountDeletionService();
  final _passwordController = TextEditingController();
  final _reasonController = TextEditingController();
  bool _obscure = true;
  bool _sending = false;
  String? _passwordError;

  AppLocalizations get l10n => AppLocalizations.of(context)!;

  @override
  void dispose() {
    _passwordController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final password = _passwordController.text;
    if (password.isEmpty) {
      setState(() => _passwordError = l10n.deleteAccountMessageCustom16);
      return;
    }
    setState(() {
      _sending = true;
      _passwordError = null;
    });
    try {
      final ok = await _service.verifyPassword(password);
      if (!ok) {
        if (mounted) {
          setState(() => _passwordError = l10n.deleteAccountMessageCustom15);
        }
        return;
      }
      await _service.requestDeletion(reason: _reasonController.text);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.mark_email_read_outlined),
          title: Text(l10n.deleteAccountMessageCustom18),
          content: Text(l10n.deleteAccountMessageCustom19),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(MaterialLocalizations.of(dialogContext).okButtonLabel),
            ),
          ],
        ),
      );
      // Logout: prima si scollega il telefono dalle notifiche push.
      await PushNotificationService.instance.unregisterCurrentDevice();
      await Supabase.instance.client.auth.signOut();
      if (mounted) context.go('/athlete-login');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.deleteAccountMessageCustom17(error))),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _section(String title, List<String> lines, IconData icon) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  '),
                  Expanded(child: Text(line)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.deleteAccountMessageCustom1)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Text(l10n.deleteAccountMessageCustom2),
            _section(l10n.deleteAccountMessageCustom3, [
              l10n.deleteAccountMessageCustom4,
              l10n.deleteAccountMessageCustom5,
              l10n.deleteAccountMessageCustom6,
            ], Icons.delete_outline),
            _section(l10n.deleteAccountMessageCustom7, [
              l10n.deleteAccountMessageCustom8,
            ], Icons.inventory_2_outlined),
            _section(l10n.deleteAccountMessageCustom9, [
              l10n.deleteAccountMessageCustom10,
            ], Icons.schedule_outlined),
            const SizedBox(height: 24),
            TextField(
              controller: _reasonController,
              enabled: !_sending,
              maxLines: 3,
              minLines: 1,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: l10n.deleteAccountMessageCustom11,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _passwordController,
              enabled: !_sending,
              obscureText: _obscure,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: l10n.deleteAccountMessageCustom12,
                helperText: l10n.deleteAccountMessageCustom13,
                errorText: _passwordError,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                foregroundColor: theme.colorScheme.onError,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _sending ? null : _submit,
              icon: _sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.person_remove_outlined),
              label: Text(l10n.deleteAccountMessageCustom14),
            ),
          ],
        ),
      ),
    );
  }
}
