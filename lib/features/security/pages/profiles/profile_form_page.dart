import 'package:boulder_competition/shared/help/help_button.dart';
import 'package:boulder_competition/core/services/email_service.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
//import 'package:go_router/go_router.dart';

import '../../../../shared/app_snackbar.dart';
import '../../data/security_profile_service.dart';
import '../../widgets/user_already_exists_dialog.dart';
import 'package:boulder_competition/l10n/app_localizations.dart';

class ProfileFormPage extends StatefulWidget {
  final String? profileId; // se presente -> cancella
  final String? nome;
  final String? cognome;
  final String? email;

  const ProfileFormPage({
    super.key,
    this.profileId,
    this.nome,
    this.cognome,
    this.email,
  });

  @override
  State<ProfileFormPage> createState() => _ProfileFormPageState();
}

class _ProfileFormPageState extends State<ProfileFormPage> {
  final service = SecurityProfileService(
    Supabase.instance.client,
    EmailService(Supabase.instance.client),
  );

  bool loading = false;
  bool checkingAdmin = true;
  bool isLastAdmin = false;

  /// "Cancello tutti i dati": cancella anche i dati del socio e i suoi file.
  bool deleteAllData = false;

  @override
  void initState() {
    super.initState();
    if (widget.profileId != null) {
      _checkLastAdmin();
    }
  }

  Future<void> _checkLastAdmin() async {
    final result = await service.isLastAdmin(widget.profileId!);
    if (!mounted) return;
    setState(() {
      isLastAdmin = result;
      checkingAdmin = false;
    });
  }

  AppLocalizations get l10n => AppLocalizations.of(context)!;

  final formKey = GlobalKey<FormState>();

  final cognomeCtrl = TextEditingController();
  final nomeCtrl = TextEditingController();
  final emailCtrl = TextEditingController();

  bool get isDelete => widget.profileId != null;

  @override
  void dispose() {
    cognomeCtrl.dispose();
    nomeCtrl.dispose();
    emailCtrl.dispose();
    super.dispose();
  }

  // =======================================================
  // CREATE USER
  // =======================================================

  Future<void> createUser() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      await service.registerClubUser(
        email: emailCtrl.text.trim(),
        nome: nomeCtrl.text.trim(),
        cognome: cognomeCtrl.text.trim(),
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } on UserAlreadyExistsException {
      if (!mounted) return;
      await showUserAlreadyExistsDialog(context);
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.error(
        context,
        l10n.administrationMessageCustom107(e.toString()),
      ); // 'Errore creazione: {error}'
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> deleteUser() async {
    if (widget.profileId == null) return;

    // Cancellazione di tutti i dati: definitiva, seconda conferma.
    if (deleteAllData) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: Icon(Icons.warning_amber_rounded, color: Colors.red.shade700),
          title: Text(l10n.deleteAllDataMessageCustom3),
          content: Text(l10n.deleteAllDataMessageCustom4),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.administrationMessageCustom118), // 'Annulla'
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.administrationMessageCustom119), // 'Cancella'
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => loading = true);

    try {
      final result = await service.deleteClubUser(
        profileId: widget.profileId!,
        deleteAllData: deleteAllData,
      );

      if (!mounted) return;

      if (deleteAllData) {
        final fileErrors = (result['fileErrors'] as List?) ?? const [];
        if (fileErrors.isEmpty) {
          AppSnackbar.success(
            context,
            l10n.deleteAllDataMessageCustom5(
              (result['deletedFiles'] ?? 0).toString(),
            ),
          );
        } else {
          AppSnackbar.error(
            context,
            l10n.deleteAllDataMessageCustom6(fileErrors.join('; ')),
          );
        }
      }

      Navigator.pop(context, true);
    } catch (e, stack) {
      debugPrint('DELETE ERROR: $e');
      debugPrintStack(stackTrace: stack);

      if (!mounted) return;

      AppSnackbar.error(
        context,
        l10n.administrationMessageCustom108(e.toString()),
      ); // 'Errore eliminazione: {error}'
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  // =======================================================
  // UI
  // =======================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isDelete
              ? l10n
                    .administrationMessageCustom109 // 'Cancella Utente'
              : l10n.administrationMessageCustom96,
        ), // 'Nuovo Utente'
        actions: const [HelpButton(), SizedBox(width: 8)],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: isDelete ? _buildDeleteView(l10n) : _buildCreateView(l10n),
      ),
    );
  }

  // =======================================================
  // CREATE VIEW
  // =======================================================

  Widget _buildCreateView(AppLocalizations l10n) {
    return Form(
      key: formKey,
      child: ListView(
        children: [
          TextFormField(
            controller: cognomeCtrl,
            decoration: InputDecoration(
              labelText: l10n.administrationMessageCustom110,
            ), // 'Cognome'
            validator: (v) => v == null || v.isEmpty
                ? l10n.administrationMessageCustom111
                : null, // 'Obbligatorio'
          ),

          TextFormField(
            controller: nomeCtrl,
            decoration: InputDecoration(
              labelText: l10n.administrationMessageCustom112,
            ), // 'Nome'
            validator: (v) => v == null || v.isEmpty
                ? l10n.administrationMessageCustom111
                : null, // 'Obbligatorio'
          ),

          TextFormField(
            controller: emailCtrl,
            decoration: InputDecoration(
              labelText: l10n.administrationMessageCustom113,
            ), // 'Email'
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              final email = value?.trim() ?? '';

              if (email.isEmpty) {
                return l10n
                    .administrationMessageCustom114; // 'Email obbligatoria'
              }

              final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

              if (!emailRegex.hasMatch(email)) {
                return l10n
                    .administrationMessageCustom115; // 'Formato email non valido'
              }

              return null;
            },
          ),

          const SizedBox(height: 24),

          ElevatedButton(
            onPressed: loading ? null : createUser,
            child: Text(l10n.administrationMessageCustom116), // 'Crea utente'
          ),
        ],
      ),
    );
  }

  // =======================================================
  // DELETE VIEW
  // =======================================================
  Widget _buildDeleteView(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.administrationMessageCustom117, // 'Conferma eliminazione utente'
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),

        if (isLastAdmin)
          Card(
            color: Colors.red.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.administrationMessageCustom172, // 'Impossibile eliminare questo utente: è l'unico amministratore del sistema.'
                style: TextStyle(color: Colors.red.shade900),
              ),
            ),
          ),

        const SizedBox(height: 16),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${widget.cognome ?? ''} ${widget.nome ?? ''}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(widget.email ?? ''),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Cancella anche tutti i dati del socio collegato e i suoi file.
        // Checkbox + testo che va a capo (CheckboxListTile taglia le
        // descrizioni lunghe).
        Card(
          color: deleteAllData ? Colors.red.shade50 : null,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: loading
                ? null
                : () => setState(() => deleteAllData = !deleteAllData),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 16, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: deleteAllData,
                    onChanged: loading
                        ? null
                        : (v) => setState(() => deleteAllData = v ?? false),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.deleteAllDataMessageCustom1, // 'Cancello tutti i dati'
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.deleteAllDataMessageCustom2,
                            softWrap: true,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 24),

        Row(
          children: [
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.administrationMessageCustom118), // 'Annulla'
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: (loading || checkingAdmin || isLastAdmin)
                  ? null
                  : deleteUser,
              icon: const Icon(Icons.delete),
              label: Text(l10n.administrationMessageCustom119), // 'Cancella'
            ),
          ],
        ),
      ],
    );
  }
}
