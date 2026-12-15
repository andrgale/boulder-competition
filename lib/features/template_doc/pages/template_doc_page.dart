import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/permission_service.dart';
import '../../../shared/widgets/base_page.dart';
import '../data/template_doc_service.dart';
import '../models/template_doc_model.dart';
import '../utils/template_doc_placeholders.dart';

class TemplateDocPage extends StatefulWidget {
  const TemplateDocPage({super.key});

  @override
  State<TemplateDocPage> createState() => _TemplateDocPageState();
}

class _TemplateDocPageState extends State<TemplateDocPage> {
  AppLocalizations get l10n => AppLocalizations.of(context)!;

  final _service = TemplateDocService();
  final _searchC = TextEditingController();

  List<TemplateDocModel> _items = [];
  String? _tipoFilter;
  bool _loading = true;
  bool _canWrite = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _searchC.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final allowed = await PermissionService.hasPermission('template.doc.write');
    if (!mounted) return;
    setState(() => _canWrite = allowed);
    if (allowed) {
      await _load();
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final items = await _service.list();
      if (!mounted) return;
      setState(() => _items = items);
    } catch (e) {
      _msg('${l10n.templateDocMessageCustom54}: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _msg(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _open(String path) async {
    final changed = await context.push<bool>(path);
    if (changed == true) _load();
  }

  Future<void> _delete(TemplateDocModel t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.codice),
        content: Text(l10n.templateDocMessageCustom21(t.codice)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.templateDocMessageCustom51),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await _service.delete(t.id);
      _msg(l10n.templateDocMessageCustom22);
      _load();
    } catch (e) {
      _msg('${l10n.templateDocMessageCustom54}: $e');
    }
  }

  Future<void> _duplicate(TemplateDocModel t) async {
    final active = _items.where((e) => e.attivo).toList();
    final result = await showDialog<_DuplicateTemplateResult>(
      context: context,
      builder: (_) => _DuplicateTemplateDialog(
        activeTemplates: active,
        // Precompila con il template della riga, se attivo.
        initialSource: t.attivo ? t : null,
      ),
    );
    if (result == null) return;

    try {
      final newId = await _service.duplicate(
        sourceTemplateId: result.source.id,
        codice: result.codice,
        descrizione: result.descrizione,
      );
      _msg(l10n.templateDocMessageCustom64); // 'Template duplicato in bozza'
      await _load();
      if (!mounted) return;
      _open('/security/doc/edit/$newId');
    } catch (e) {
      _msg(
        e.toString().contains('TEMPLATE_CODE_DUPLICATE')
            ? l10n.templateDocMessageCustom25 // 'Esiste già un template con questo codice'
            : '${l10n.templateDocMessageCustom54}: $e',
      );
    }
  }

  List<TemplateDocModel> get _filtered {
    final q = _searchC.text.trim().toLowerCase();
    return _items.where((t) {
      if (_tipoFilter != null && t.tipo != _tipoFilter) return false;
      if (q.isEmpty) return true;
      return t.codice.toLowerCase().contains(q) ||
          t.descrizione.toLowerCase().contains(q);
    }).toList();
  }

  Color _statoColor(String? s) {
    switch (s) {
      case 'pubblicato':
        return Colors.green;
      case 'archiviato':
        return Colors.grey;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BasePage(
      showBackButton: true,
      backRoute: '/security',
      title: l10n.templateDocMessageCustom1,
      subtitle: l10n.templateDocMessageCustom2,
      actions: [
        if (_canWrite)
          FilledButton.icon(
            onPressed: () => _open('/security/doc/new'),
            icon: const Icon(Icons.add),
            label: Text(l10n.templateDocMessageCustom3),
          ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : !_canWrite
          ? Center(child: Text(l10n.templateDocMessageCustom20))
          : _buildContent(),
    );
  }

  Widget _buildContent() {
    final list = _filtered;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchC,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.templateDocMessageCustom5,
                ),
              ),
            ),
            const SizedBox(width: 16),
            SizedBox(
              width: 220,
              child: DropdownButtonFormField<String?>(
                initialValue: _tipoFilter,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.templateDocMessageCustom9,
                ),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(l10n.templateDocMessageCustom6),
                  ),
                  ...TemplateDocLabels.tipi.map(
                    (t) => DropdownMenuItem<String?>(
                      value: t,
                      child: Text(TemplateDocLabels.tipo(l10n, t)),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _tipoFilter = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: list.isEmpty
              ? Center(child: Text(l10n.templateDocMessageCustom19))
              : ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final t = list[i];
                    return Card(
                      child: ListTile(
                        onTap: () => _open('/security/doc/edit/${t.id}'),
                        leading: Icon(
                          t.tipo == 'privacy'
                              ? Icons.privacy_tip_outlined
                              : Icons.description_outlined,
                        ),
                        title: Text('${t.codice} — ${t.descrizione}'),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  TemplateDocLabels.tipo(l10n, t.tipo),
                                ),
                              ),
                              Chip(
                                visualDensity: VisualDensity.compact,
                                side: BorderSide(
                                  color: _statoColor(t.ultimoStato),
                                ),
                                label: Text(
                                  t.ultimaVersione == null
                                      ? '-'
                                      : 'v${t.ultimaVersione} · ${TemplateDocLabels.stato(l10n, t.ultimoStato ?? 'bozza')}',
                                ),
                              ),
                              Text(
                                '${l10n.templateDocMessageCustom55}: '
                                '${t.versionePubblicata != null ? 'v${t.versionePubblicata}' : l10n.templateDocMessageCustom56}',
                              ),
                              if (!t.attivo)
                                Text(
                                  '(${l10n.templateDocMessageCustom18}: ✗)',
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: l10n.templateDocMessageCustom52,
                              icon: const Icon(Icons.edit),
                              onPressed: () =>
                                  _open('/security/doc/edit/${t.id}'),
                            ),
                            IconButton(
                              tooltip: l10n.templateDocMessageCustom60, // 'Duplica'
                              icon: const Icon(Icons.copy_outlined),
                              onPressed: () => _duplicate(t),
                            ),
                            IconButton(
                              tooltip: l10n.templateDocMessageCustom51,
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _delete(t),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _DuplicateTemplateResult {
  const _DuplicateTemplateResult({
    required this.source,
    required this.codice,
    required this.descrizione,
  });
  final TemplateDocModel source;
  final String codice;
  final String descrizione;
}

/// Popup "Duplica template": codice e descrizione del nuovo template e
/// template da copiare (lookup sui soli template attivi).
class _DuplicateTemplateDialog extends StatefulWidget {
  const _DuplicateTemplateDialog({
    required this.activeTemplates,
    this.initialSource,
  });

  final List<TemplateDocModel> activeTemplates;
  final TemplateDocModel? initialSource;

  @override
  State<_DuplicateTemplateDialog> createState() =>
      _DuplicateTemplateDialogState();
}

class _DuplicateTemplateDialogState extends State<_DuplicateTemplateDialog> {
  final _formKey = GlobalKey<FormState>();
  final _codiceC = TextEditingController();
  final _descC = TextEditingController();
  final _sourceC = TextEditingController();
  TemplateDocModel? _source;

  @override
  void initState() {
    super.initState();
    _setSource(widget.initialSource);
  }

  @override
  void dispose() {
    _codiceC.dispose();
    _descC.dispose();
    _sourceC.dispose();
    super.dispose();
  }

  void _setSource(TemplateDocModel? t) {
    _source = t;
    _sourceC.text = t == null ? '' : '${t.codice} — ${t.descrizione}';
  }

  Future<void> _pickSource() async {
    final picked = await showDialog<TemplateDocModel>(
      context: context,
      builder: (_) => _ActiveTemplateDocPickerDialog(
        templates: widget.activeTemplates,
        selectedId: _source?.id,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _setSource(picked));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.templateDocMessageCustom61), // 'Duplica template'
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _codiceC,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  TextInputFormatter.withFunction(
                    (o, n) => n.copyWith(text: n.text.toUpperCase()),
                  ),
                ],
                decoration: InputDecoration(
                  labelText: l10n.templateDocMessageCustom7, // 'Codice'
                ),
                validator: (v) {
                  final s = (v ?? '').trim();
                  if (s.isEmpty) return l10n.templateDocMessageCustom23;
                  if (!RegExp(r'^[A-Z0-9_]{2,60}$').hasMatch(s)) {
                    return l10n.templateDocMessageCustom24;
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _descC,
                decoration: InputDecoration(
                  labelText: l10n.templateDocMessageCustom8, // 'Descrizione'
                ),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? l10n.templateDocMessageCustom23
                    : null,
              ),
              TextFormField(
                controller: _sourceC,
                readOnly: true,
                onTap: _pickSource,
                decoration: InputDecoration(
                  labelText:
                      l10n.templateDocMessageCustom62, // 'Template da copiare'
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: _pickSource,
                  ),
                ),
                validator: (_) =>
                    _source == null ? l10n.templateDocMessageCustom23 : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.templateDocMessageCustom58), // 'Annulla'
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(
              context,
              _DuplicateTemplateResult(
                source: _source!,
                codice: _codiceC.text.trim().toUpperCase(),
                descrizione: _descC.text.trim(),
              ),
            );
          },
          child: Text(l10n.templateDocMessageCustom63), // 'Crea in bozza'
        ),
      ],
    );
  }
}

/// Lookup dei template documenti attivi, con ricerca per codice/descrizione.
class _ActiveTemplateDocPickerDialog extends StatefulWidget {
  const _ActiveTemplateDocPickerDialog({
    required this.templates,
    this.selectedId,
  });

  final List<TemplateDocModel> templates;
  final String? selectedId;

  @override
  State<_ActiveTemplateDocPickerDialog> createState() =>
      _ActiveTemplateDocPickerDialogState();
}

class _ActiveTemplateDocPickerDialogState
    extends State<_ActiveTemplateDocPickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final q = _query.toLowerCase();
    final items = widget.templates
        .where(
          (t) =>
              q.isEmpty ||
              t.codice.toLowerCase().contains(q) ||
              t.descrizione.toLowerCase().contains(q),
        )
        .toList();

    return AlertDialog(
      title: Text(l10n.templateDocMessageCustom62), // 'Template da copiare'
      content: SizedBox(
        width: 480,
        height: 420,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.templateDocMessageCustom5,
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Text(
                        l10n.templateDocMessageCustom65,
                      ), // 'Nessun template attivo'
                    )
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final t = items[i];
                        return ListTile(
                          selected: t.id == widget.selectedId,
                          leading: Icon(
                            t.tipo == 'privacy'
                                ? Icons.privacy_tip_outlined
                                : Icons.description_outlined,
                          ),
                          title: Text(t.codice),
                          subtitle: Text(
                            '${t.descrizione}\n'
                            '${TemplateDocLabels.tipo(l10n, t.tipo)} · '
                            '${l10n.templateDocMessageCustom55}: '
                            '${t.versionePubblicata != null ? 'v${t.versionePubblicata}' : l10n.templateDocMessageCustom56}',
                          ),
                          isThreeLine: true,
                          onTap: () => Navigator.pop(context, t),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.templateDocMessageCustom58), // 'Annulla'
        ),
      ],
    );
  }
}
