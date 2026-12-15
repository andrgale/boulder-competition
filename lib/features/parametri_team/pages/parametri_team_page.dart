import 'dart:typed_data';


import 'package:boulder_competition/shared/help/help_button.dart';
import 'package:boulder_competition/core/services/permission_service.dart';
import 'package:boulder_competition/core/services/theme_mode_controller.dart';
import 'package:boulder_competition/features/parametri_team/data/parametri_team_service.dart';
import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

// Adatta il percorso al tuo progetto (dipende dall'output-dir di l10n.yaml).
import '../models/parametri_team_model.dart';
import '../widgets/parametri_doc_tab.dart';
import '../widgets/parametri_mail_tab.dart';


class ParametriTeamPage extends StatefulWidget {
  const ParametriTeamPage({super.key, this.service});

  /// Permette di iniettare un service (es. nei test).
  final ParametriTeamService? service;

  @override
  State<ParametriTeamPage> createState() => _ParametriTeamPageState();
}

class _ParametriTeamPageState extends State<ParametriTeamPage> {
  final _formKey = GlobalKey<FormState>();
  final _denominazioneCtrl = TextEditingController();
  final _senderNameCtrl = TextEditingController();

  late final ParametriTeamService _service;

  ThemeMode _tema = ThemeMode.light;

  /// Logo salvato (path nel bucket) e immagine mostrata in pagina.
  String? _pathLogo;
  Uint8List? _logoBytes;
  bool _loadingLogo = false;

  /// Logo scelto ma non ancora salvato: viene caricato con "Salva".
  ({Uint8List bytes, String extension})? _pendingLogo;

  /// Logo da togliere con "Salva" (path_logo svuotato, file cancellato).
  bool _removeLogo = false;

  /// PDF dell'informativa privacy (path nel bucket privacy). Si carica e si
  /// toglie subito, senza "Salva".
  String? _pathPrivacy;
  bool _privacyBusy = false;

  /// C'è un logo da poter togliere: in anteprima, appena scelto, oppure
  /// salvato ma non scaricabile.
  bool get _hasLogo =>
      _logoBytes != null ||
      _pendingLogo != null ||
      (!_removeLogo && (_pathLogo?.isNotEmpty ?? false));

  bool _loading = true;
  bool canWrite = false;
  bool checkingPermission = true;
  bool _saving = false;
  bool _loadError = false;
  bool _notFound = false;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ParametriTeamService();
    _load();
    checkPermission();
  }

  @override
  void dispose() {
    _denominazioneCtrl.dispose();
    _senderNameCtrl.dispose();
    super.dispose();
  }

  Future<void> checkPermission() async {
    final allowed = await PermissionService.hasPermission('parametri.write');
    if (!mounted) return;
    setState(() {
      canWrite = allowed;
      checkingPermission = false;
    });
  }

  Future<void> _load() async {
    try {
      final parametri = await _service.getParametriTeam();
      if (!mounted) return;
      if (parametri == null) {
        setState(() {
          _notFound = true;
          _loading = false;
        });
        return;
      }
      _denominazioneCtrl.text = parametri.denominazione;
      _senderNameCtrl.text = parametri.senderName;
      setState(() {
        _tema = ThemeModeController.fromDb(parametri.tema);
        _pathLogo = parametri.pathLogo;
        _pathPrivacy = parametri.pathPrivacy;
        _loading = false;
      });
      await _loadLogo(parametri.pathLogo);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = true;
        _loading = false;
      });
    }
  }

  Future<void> _loadLogo(String? path) async {
    if (path == null || path.isEmpty) {
      if (mounted) setState(() => _logoBytes = null);
      return;
    }
    setState(() => _loadingLogo = true);
    try {
      final bytes = await _service.downloadLogo(path);
      if (!mounted) return;
      setState(() => _logoBytes = bytes);
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        AppLocalizations.of(context)!.parametriMessageCustom29(error.toString()),
      );
    } finally {
      if (mounted) setState(() => _loadingLogo = false);
    }
  }

  Future<void> _pickLogo() async {
    final l10n = AppLocalizations.of(context)!;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: kTeamLogoMimeTypes.keys.toList(),
      withData: true,
    );
    if (!mounted || result == null || result.files.isEmpty) return;
    final file = result.files.single;
    final extension = file.name.split('.').last.toLowerCase();
    final bytes = file.bytes;
    if (bytes == null ||
        bytes.isEmpty ||
        !kTeamLogoMimeTypes.containsKey(extension)) {
      _showMessage(l10n.parametriMessageCustom27);
      return;
    }
    if (bytes.length > kTeamLogoMaxBytes) {
      _showMessage(
        l10n.parametriMessageCustom28(
          (kTeamLogoMaxBytes ~/ (1024 * 1024)).toString(),
        ),
      );
      return;
    }
    setState(() {
      _pendingLogo = (bytes: bytes, extension: extension);
      _logoBytes = bytes;
      _removeLogo = false;
    });
  }

  Future<void> _pickPrivacyPdf() async {
    final l10n = AppLocalizations.of(context)!;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      withData: true,
    );
    if (!mounted || result == null || result.files.isEmpty) return;
    final file = result.files.single;
    final bytes = file.bytes;
    final isPdf = file.name.toLowerCase().endsWith('.pdf');
    if (bytes == null || bytes.isEmpty || !isPdf) {
      _showMessage(l10n.privacyPdfMessageCustom7);
      return;
    }
    if (bytes.length > kPrivacyPdfMaxBytes) {
      _showMessage(
        l10n.privacyPdfMessageCustom8(
          (kPrivacyPdfMaxBytes ~/ (1024 * 1024)).toString(),
        ),
      );
      return;
    }
    setState(() => _privacyBusy = true);
    try {
      final path = await _service.uploadPrivacyPdf(
        bytes: bytes,
        previousPath: _pathPrivacy,
      );
      if (!mounted) return;
      setState(() => _pathPrivacy = path);
      _showMessage(l10n.privacyPdfMessageCustom9);
    } catch (error) {
      if (mounted) _showMessage(l10n.privacyPdfMessageCustom11(error));
    } finally {
      if (mounted) setState(() => _privacyBusy = false);
    }
  }

  Future<void> _openPrivacyPdf() async {
    final path = _pathPrivacy;
    if (path == null || path.isEmpty) return;
    final url = Uri.parse(_service.privacyPublicUrl(path));
    final opened = await launchUrl(
      url,
      mode: LaunchMode.externalApplication,
      webOnlyWindowName: '_blank',
    );
    if (!opened && mounted) _showMessage(url.toString());
  }

  Future<void> _removePrivacyPdf() async {
    final path = _pathPrivacy;
    if (path == null || path.isEmpty) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.privacyPdfMessageCustom6),
        content: Text(l10n.privacyPdfMessageCustom12),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              MaterialLocalizations.of(dialogContext).cancelButtonLabel,
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.privacyPdfMessageCustom6),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _privacyBusy = true);
    try {
      await _service.removePrivacyPdf(path);
      if (!mounted) return;
      setState(() => _pathPrivacy = null);
      _showMessage(l10n.privacyPdfMessageCustom10);
    } catch (error) {
      if (mounted) _showMessage(l10n.privacyPdfMessageCustom11(error));
    } finally {
      if (mounted) setState(() => _privacyBusy = false);
    }
  }

  /// Toglie il logo dall'anteprima; diventa effettivo con "Salva".
  void _clearLogo() {
    setState(() {
      _pendingLogo = null;
      _logoBytes = null;
      _removeLogo = true;
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (!canWrite) return;
    final l10n = AppLocalizations.of(context)!;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);
    String? uploadedPath;
    try {
      // Logo nuovo: caricato prima del salvataggio, il path va nel record.
      final pending = _pendingLogo;
      if (pending != null) {
        uploadedPath = await _service.uploadLogo(
          bytes: pending.bytes,
          extension: pending.extension,
        );
      }
      final previousLogo = _pathLogo;
      final saved = await _service.updateParametriTeam(
        ParametriTeamModel(
          denominazione: _denominazioneCtrl.text.trim(),
          senderName: _senderNameCtrl.text.trim(),
          pathLogo: uploadedPath ?? (_removeLogo ? null : previousLogo),
          tema: ThemeModeController.toDb(_tema),
        ),
      );
      // Il nuovo tema del team vale subito per chi non ha una scelta propria.
      ThemeModeController.setTeamDefault(
        ThemeModeController.fromDb(saved.tema),
      );
      // Il vecchio logo non serve più (best effort): sostituito o rimosso.
      if ((uploadedPath != null || _removeLogo) &&
          previousLogo != null &&
          previousLogo.isNotEmpty &&
          previousLogo != uploadedPath) {
        try {
          await _service.deleteLogo(previousLogo);
        } catch (_) {}
      }
      uploadedPath = null;
      if (!mounted) return;
      setState(() {
        _pathLogo = saved.pathLogo;
        _pendingLogo = null;
        _removeLogo = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.parametriMessageCustom12), // "Parametri salvati con successo"
        ),
      );

    } catch (_) {
      // Logo caricato ma record non salvato: lo rimuovo (best effort).
      final orphan = uploadedPath;
      if (orphan != null) {
        try {
          await _service.deleteLogo(orphan);
        } catch (_) {}
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.parametriMessageCustom13), // "Errore durante il salvataggio dei parametri"
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.parametriMessageCustom1), // "Parametri team"
          actions: const [HelpButton(), SizedBox(width: 8)],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: l10n.parametriMessageCustom19), // "Generali"
              Tab(text: l10n.parametriMessageCustom20), // "Documenti"
              Tab(text: l10n.parametriMessageCustom21), // "Mail"
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildBody(l10n), // Tab "Generali"
            const ParametriDocTab(), // Tab "Documenti"
            const ParametriMailTab(), // Tab "Mail"
          ],
        ),
      ),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_loading || checkingPermission) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError) {
      return Center(
        child: Text(l10n.parametriMessageCustom14), // "Errore durante il caricamento dei parametri"
      );
    }
    if (_notFound) {
      return Center(
        child: Text(l10n.parametriMessageCustom15), // "Parametri team non trovati"
      );
    }

    final requiredMsg = l10n.parametriMessageCustom10; // "Campo obbligatorio"
    String? requiredValidator(String? v) =>
        (v == null || v.trim().isEmpty) ? requiredMsg : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _denominazioneCtrl,
              enabled: canWrite,
              decoration: InputDecoration(
                labelText: l10n.parametriMessageCustom2, // "Denominazione"
                border: const OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
              validator: requiredValidator,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _senderNameCtrl,
              enabled: canWrite,
              decoration: InputDecoration(
                labelText: l10n.parametriMessageCustom23, // "Mittente delle mail"
                border: const OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
              validator: requiredValidator,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<ThemeMode>(
              initialValue: _tema,
              decoration: InputDecoration(
                labelText: l10n.parametriMessageCustom31, // "Tema predefinito"
                helperText: l10n.parametriMessageCustom32,
                helperMaxLines: 2,
                border: const OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(
                  value: ThemeMode.light,
                  child: Text(l10n.themeMessageCustom3), // "Chiaro"
                ),
                DropdownMenuItem(
                  value: ThemeMode.dark,
                  child: Text(l10n.themeMessageCustom4), // "Scuro"
                ),
                DropdownMenuItem(
                  value: ThemeMode.system,
                  child: Text(l10n.themeMessageCustom5), // "Come il sistema"
                ),
              ],
              onChanged: canWrite
                  ? (value) {
                      if (value != null) setState(() => _tema = value);
                    }
                  : null,
            ),
            const SizedBox(height: 16),
            _buildLogoSection(l10n),
            const SizedBox(height: 16),
            _buildPrivacyPdfSection(l10n),
            const SizedBox(height: 8),
            if (canWrite) ...[
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.parametriMessageCustom9), // "Salva"
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPrivacyPdfSection(AppLocalizations l10n) {
    final hasPdf = _pathPrivacy?.isNotEmpty ?? false;
    final enabled = canWrite && !_saving && !_privacyBusy;
    final theme = Theme.of(context);
    return InputDecorator(
      decoration: InputDecoration(
        labelText: l10n.privacyPdfMessageCustom1, // "Informativa privacy (PDF)"
        helperText: l10n.privacyPdfMessageCustom13, // salvato subito
        border: const OutlineInputBorder(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hasPdf ? Icons.picture_as_pdf : Icons.picture_as_pdf_outlined,
                color: hasPdf ? Colors.red.shade700 : theme.disabledColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasPdf
                      ? l10n.privacyPdfMessageCustom3
                      : l10n.privacyPdfMessageCustom2,
                ),
              ),
              if (_privacyBusy)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: enabled ? _pickPrivacyPdf : null,
                icon: const Icon(Icons.upload_outlined),
                label: Text(l10n.privacyPdfMessageCustom4), // "Carica PDF"
              ),
              OutlinedButton.icon(
                onPressed: hasPdf && !_privacyBusy ? _openPrivacyPdf : null,
                icon: const Icon(Icons.open_in_new),
                label: Text(l10n.privacyPdfMessageCustom5), // "Apri"
              ),
              OutlinedButton.icon(
                onPressed: enabled && hasPdf ? _removePrivacyPdf : null,
                icon: const Icon(Icons.delete_outline),
                label: Text(l10n.privacyPdfMessageCustom6), // "Rimuovi PDF"
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLogoSection(AppLocalizations l10n) {
    final bytes = _logoBytes;
    return InputDecorator(
      decoration: InputDecoration(
        labelText: l10n.parametriMessageCustom25, // "Logo team"
        border: const OutlineInputBorder(),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: _loadingLogo
                ? const CircularProgressIndicator()
                : bytes == null
                ? Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      l10n.parametriMessageCustom30, // "Nessun logo caricato"
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      bytes,
                      width: 120,
                      height: 120,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.broken_image_outlined),
                    ),
                  ),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: canWrite && !_saving ? _pickLogo : null,
                  icon: const Icon(Icons.upload_outlined),
                  label: Text(l10n.parametriMessageCustom26), // "Carica immagine"
                ),
                OutlinedButton.icon(
                  onPressed: canWrite && !_saving && _hasLogo
                      ? _clearLogo
                      : null,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.parametriMessageCustom33), // "Rimuovi logo"
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
