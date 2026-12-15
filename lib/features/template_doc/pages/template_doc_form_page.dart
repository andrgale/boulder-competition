import 'package:boulder_competition/features/template_doc/utils/template_doc_text_decoder.dart';
import 'package:boulder_competition/l10n/app_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';


import '../../../core/services/permission_service.dart';
import '../../../shared/widgets/base_page.dart';
import '../data/template_doc_service.dart';
import '../models/template_doc_model.dart';
import '../utils/template_doc_pdf_builder.dart';
import '../utils/template_doc_placeholders.dart';

class TemplateDocFormPage extends StatefulWidget {
  final String? templateId;

  const TemplateDocFormPage({super.key, this.templateId});

  @override
  State<TemplateDocFormPage> createState() => _TemplateDocFormPageState();
}

class _TemplateDocFormPageState extends State<TemplateDocFormPage> {
  AppLocalizations get l10n => AppLocalizations.of(context)!;

  static const int _maxLogos = 4;
  static const int _maxLogoBytes = 1024 * 1024;

  final _service = TemplateDocService();
  final _formKey = GlobalKey<FormState>();

  final _codiceC = TextEditingController();
  final _descC = TextEditingController();
  final _testoC = TextEditingController();

  /// Larghezza fissa (in caratteri) con cui inserire le variabili; vuoto =
  /// variabile libera, che occupa lo spazio del suo valore.
  final _varWidthC = TextEditingController();

  /// Tipo documento: vuoto per un nuovo template (va scelto, nessun default).
  String? _tipo;
  bool _attivo = true;
  List<TemplateDocLogoItem> _logos = [];
  List<TemplateDocVersionModel> _versions = [];

  bool _loading = true;
  bool _saving = false;
  bool _previewing = false;
  bool _canWrite = false;

  bool get _isEdit => widget.templateId != null;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _codiceC.dispose();
    _descC.dispose();
    _testoC.dispose();
    _varWidthC.dispose();
    super.dispose();
  }

  // ── LOAD ───────────────────────────────────────────────
  Future<void> _init() async {
    try {
      final allowed = await PermissionService.hasPermission('template.doc.write');
      if (!mounted) return;
      _canWrite = allowed;
      if (allowed && _isEdit) await _load();
    } catch (e) {
      _msg('${l10n.templateDocMessageCustom54}: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _load() async {
    final t = await _service.getById(widget.templateId!);
    final versions = await _service.getVersions(widget.templateId!);
    if (!mounted) return;

    if (t != null) {
      _codiceC.text = t.codice;
      _descC.text = t.descrizione;
      _tipo = t.tipo;
      _attivo = t.attivo;
    }
    setState(() => _versions = versions);

    // l'editor parte dall'ultima versione (bozza o pubblicata)
    if (versions.isNotEmpty) await _applyVersion(versions.first);
  }

  Future<void> _applyVersion(TemplateDocVersionModel v) async {
    final items = <TemplateDocLogoItem>[];
    for (final p in v.logoPaths) {
      items.add(TemplateDocLogoItem(
        path: p,
        bytes: await _service.downloadLogo(p),
        extension: p.toLowerCase().endsWith('.png') ? 'png' : 'jpg',
      ));
    }
    if (!mounted) return;
    setState(() {
      _testoC.text = v.testo;
      _logos = items;
    });
  }

  Future<void> _restore(TemplateDocVersionModel v) async {
    try {
      await _applyVersion(v);
      _msg(l10n.templateDocMessageCustom42(v.versione));
    } catch (e) {
      _msg('${l10n.templateDocMessageCustom54}: $e');
    }
  }

  void _msg(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  // ── EDITOR ─────────────────────────────────────────────
  void _insertPlaceholder(String key) {
    final c = _testoC;
    final width = int.tryParse(_varWidthC.text.trim());
    final token = width != null && width > 0 ? '<<$key:$width>>' : '<<$key>>';
    final sel = c.selection;
    final start = sel.isValid ? sel.start : c.text.length;
    final end = sel.isValid ? sel.end : c.text.length;
    c.value = c.value.copyWith(
      text: c.text.replaceRange(start, end, token),
      selection: TextSelection.collapsed(offset: start + token.length),
    );
    setState(() {});
  }

  /// Avvolge la selezione con [open] e [close] (se omesso, usa [open]).
  void _wrapSelection(String open, [String? close]) {
    final closing = close ?? open;
    final c = _testoC;
    final sel = c.selection;
    final start = sel.isValid ? sel.start : c.text.length;
    final end = sel.isValid ? sel.end : c.text.length;
    final selected = c.text.substring(start, end);
    c.value = c.value.copyWith(
      text: c.text.replaceRange(start, end, '$open$selected$closing'),
      selection: selected.isEmpty
          ? TextSelection.collapsed(offset: start + open.length)
          : TextSelection(
              baseOffset: start + open.length,
              extentOffset: start + open.length + selected.length,
            ),
    );
    setState(() {});
  }

  void _prefixLine(String prefix) {
    final c = _testoC;
    final sel = c.selection;
    final pos = sel.isValid ? sel.start : c.text.length;
    final lineStart = pos == 0 ? 0 : c.text.lastIndexOf('\n', pos - 1) + 1;
    c.value = c.value.copyWith(
      text: c.text.replaceRange(lineStart, lineStart, prefix),
      selection: TextSelection.collapsed(offset: pos + prefix.length),
    );
    setState(() {});
  }

  Future<void> _pickFont() async {
    var font = TemplateDocPdfBuilder.fontKeys.first;
    var size = 10.5;
    const sizes = <double>[8, 9, 10, 10.5, 11, 12, 14, 16, 18, 20, 24];

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Font'), // TODO: l10n
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: font,
                decoration: const InputDecoration(labelText: 'Font'),
                items: TemplateDocPdfBuilder.fontKeys
                    .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                    .toList(),
                onChanged: (v) => setD(() => font = v ?? font),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<double>(
                initialValue: size,
                decoration: const InputDecoration(labelText: 'Dimensione (pt)'),
                items: sizes
                    .map((s) => DropdownMenuItem(
                          value: s,
                          child: Text(s % 1 == 0 ? '${s.toInt()}' : '$s'),
                        ))
                    .toList(),
                onChanged: (v) => setD(() => size = v ?? size),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annulla'), // TODO: l10n
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Applica'), // TODO: l10n
            ),
          ],
        ),
      ),
    );

    if (ok != true) return;
    final sz = size % 1 == 0 ? '${size.toInt()}' : '$size';
    _wrapSelection('{f:$font:$sz}', '{/f}');
  }

  Future<void> _pickColor() async {
    final hex = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Colore del testo'), // TODO: l10n
        content: SizedBox(
          width: 280,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: TemplateDocPdfBuilder.colorPalette
                .map((h) => InkWell(
                      onTap: () => Navigator.pop(ctx, h),
                      customBorder: const CircleBorder(),
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: Color(int.parse('FF$h', radix: 16)),
                      ),
                    ))
                .toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annulla'), // TODO: l10n
          ),
        ],
      ),
    );
    if (hex == null) return;
    _wrapSelection('{c:#$hex}', '{/c}');
  }

  Future<void> _importTxt() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt'],
      withData: true,
    );
    final bytes = result?.files.single.bytes;
    if (bytes == null) return;
  //  debugPrint(bytes.take(16).map((e) => e.toRadixString(16).padLeft(2, '0')).join(' '));
    setState(() => _testoC.text = TemplateDocTextDecoder.decode(bytes));
  }

  // ── LOGHI ──────────────────────────────────────────────
  Future<void> _pickLogo() async {
    if (_logos.length >= _maxLogos) {
      _msg(l10n.templateDocMessageCustom30(_maxLogos));
      return;
    }
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['png', 'jpg', 'jpeg'],
      withData: true,
    );
    final file = result?.files.single;
    final bytes = file?.bytes;
    if (file == null || bytes == null) return;

    if (bytes.length > _maxLogoBytes) {
      _msg(l10n.templateDocMessageCustom31);
      return;
    }
    final ext = (file.extension ?? '').toLowerCase();
    if (!['png', 'jpg', 'jpeg'].contains(ext)) {
      _msg(l10n.templateDocMessageCustom32);
      return;
    }
    setState(() => _logos.add(TemplateDocLogoItem(
          bytes: bytes,
          extension: ext == 'png' ? 'png' : 'jpg',
        )));
  }

  void _moveLogo(int i, int delta) {
    final j = i + delta;
    if (j < 0 || j >= _logos.length) return;
    setState(() {
      final tmp = _logos[i];
      _logos[i] = _logos[j];
      _logos[j] = tmp;
    });
  }

  // ── ANTEPRIMA PDF ──────────────────────────────────────
  Future<void> _preview() async {
    setState(() => _previewing = true);
    try {
      final bytes = await TemplateDocPdfBuilder.build(
        testo: _testoC.text,
        logos: _logos.map((l) => l.bytes).toList(),
        values: TemplateDocPlaceholders.sampleValues,
      );
      if (!mounted) return;

      await showDialog(
        context: context,
        builder: (ctx) => Dialog(
          child: SizedBox(
            width: 900,
            height: 720,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.templateDocMessageCustom35,
                          style: Theme.of(ctx).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: l10n.templateDocMessageCustom57,
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PdfPreview(
                    build: (_) => bytes,
                    allowPrinting: false,
                    allowSharing: false,
                    canChangeOrientation: false,
                    canChangePageFormat: false,
                    canDebug: false,
                    pdfFileName: 'anteprima_${_codiceC.text.trim()}.pdf',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      _msg('${l10n.templateDocMessageCustom54}: $e');
    } finally {
      if (mounted) setState(() => _previewing = false);
    }
  }

  // ── SALVATAGGIO ────────────────────────────────────────
  Future<void> _save({required bool publish}) async {
    if (!_formKey.currentState!.validate()) return;

    final testo = _testoC.text.trim();
    if (testo.isEmpty) {
      _msg(l10n.templateDocMessageCustom26);
      return;
    }
    final unknown = TemplateDocPlaceholders.unknownKeys(testo);
    if (unknown.isNotEmpty) {
      _msg('${l10n.templateDocMessageCustom27} ${unknown.join(', ')}');
      return;
    }
    final unbalanced = TemplateDocPlaceholders.unbalancedLines(testo);
    if (unbalanced.isNotEmpty) {
      // TODO: spostare in l10n
      _msg('Formattazione non chiusa alla riga: ${unbalanced.join(', ')}');
      return;
    }

    setState(() => _saving = true);
    try {
      await _service.save(
        templateId: widget.templateId,
        codice: _codiceC.text.trim().toUpperCase(),
        descrizione: _descC.text.trim(),
        tipo: _tipo!, // obbligatorio: garantito dal validator del campo
        attivo: _attivo,
        testo: testo,
        logos: _logos,
        publish: publish,
      );
      if (!mounted) return;
      _msg(publish ? l10n.templateDocMessageCustom39 : l10n.templateDocMessageCustom38);

      if (_isEdit && !publish) {
        await _load(); // resta sulla pagina, aggiorna storico e path dei loghi
      } else {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (e.toString().contains('TEMPLATE_CODE_DUPLICATE')) {
        _msg(l10n.templateDocMessageCustom25);
      } else {
        _msg('${l10n.templateDocMessageCustom54}: $e');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ── UI ─────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final busy = _saving || _previewing;

    return BasePage(
      showBackButton: true,
      title: _isEdit ? l10n.templateDocMessageCustom4 : l10n.templateDocMessageCustom3,
      subtitle: l10n.templateDocMessageCustom2,
      actions: [
        if (_canWrite) ...[
          OutlinedButton.icon(
            onPressed: busy ? null : () => _save(publish: false),
            icon: const Icon(Icons.save_outlined),
            label: Text(l10n.templateDocMessageCustom36),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: busy ? null : () => _save(publish: true),
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.publish),
            label: Text(l10n.templateDocMessageCustom37),
          ),
        ],
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : !_canWrite
              ? Center(child: Text(l10n.templateDocMessageCustom20))
              : _buildForm(),
    );
  }

  Widget _buildForm() {
    final theme = Theme.of(context);
    final latest = _versions.isEmpty ? null : _versions.first;

    return SizedBox(
      width: double.infinity,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _codiceC,
                        enabled: !_isEdit, // il codice è immutabile
                        textCapitalization: TextCapitalization.characters,
                        inputFormatters: [
                          TextInputFormatter.withFunction(
                            (o, n) => n.copyWith(text: n.text.toUpperCase()),
                          ),
                        ],
                        decoration: InputDecoration(
                          labelText: l10n.templateDocMessageCustom7,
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
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _descC,
                        decoration: InputDecoration(
                          labelText: l10n.templateDocMessageCustom8,
                        ),
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? l10n.templateDocMessageCustom23
                            : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: _tipo,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.templateDocMessageCustom9,
                        ),
                        items: TemplateDocLabels.tipi
                            .map((t) => DropdownMenuItem(
                                  value: t,
                                  child: Text(TemplateDocLabels.tipo(l10n, t)),
                                ))
                            .toList(),
                        validator: (v) => v == null
                            ? l10n.templateDocMessageCustom23 // Campo obbligatorio
                            : null,
                        onChanged: (v) => setState(() => _tipo = v),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                Row(
                  children: [
                    Expanded(
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _attivo,
                        title: Text(l10n.templateDocMessageCustom18),
                        onChanged: (v) => setState(() => _attivo = v),
                      ),
                    ),
                    if (latest != null)
                      Chip(
                        label: Text(
                          '${l10n.templateDocMessageCustom13} ${latest.versione} · '
                          '${TemplateDocLabels.stato(l10n, latest.stato)}',
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── LOGHI ──
                Text(l10n.templateDocMessageCustom28, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (var i = 0; i < _logos.length; i++)
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade400),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.memory(_logos[i].bytes, height: 64),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  iconSize: 18,
                                  visualDensity: VisualDensity.compact,
                                  tooltip: l10n.templateDocMessageCustom48,
                                  icon: const Icon(Icons.arrow_left),
                                  onPressed: i == 0 ? null : () => _moveLogo(i, -1),
                                ),
                                IconButton(
                                  iconSize: 18,
                                  visualDensity: VisualDensity.compact,
                                  tooltip: l10n.templateDocMessageCustom50,
                                  icon: const Icon(Icons.close),
                                  onPressed: () => setState(() => _logos.removeAt(i)),
                                ),
                                IconButton(
                                  iconSize: 18,
                                  visualDensity: VisualDensity.compact,
                                  tooltip: l10n.templateDocMessageCustom49,
                                  icon: const Icon(Icons.arrow_right),
                                  onPressed: i == _logos.length - 1
                                      ? null
                                      : () => _moveLogo(i, 1),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    if (_logos.length < _maxLogos)
                      OutlinedButton.icon(
                        onPressed: _pickLogo,
                        icon: const Icon(Icons.add_photo_alternate),
                        label: Text(l10n.templateDocMessageCustom29),
                      ),
                  ],
                ),

                const SizedBox(height: 24),

                // ── EDITOR ──
                Text(l10n.templateDocMessageCustom33, style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Row(
                  children: [
                    IconButton(
                      tooltip: l10n.templateDocMessageCustom43,
                      icon: const Icon(Icons.title),
                      onPressed: () => _prefixLine('# '),
                    ),
                    IconButton(
                      tooltip: l10n.templateDocMessageCustom44,
                      icon: const Icon(Icons.text_fields),
                      onPressed: () => _prefixLine('## '),
                    ),
                    IconButton(
                      tooltip: l10n.templateDocMessageCustom45,
                      icon: const Icon(Icons.format_bold),
                      onPressed: () => _wrapSelection('**'),
                    ),
                    IconButton(
                      tooltip: 'Sottolineato', // TODO: l10n
                      icon: const Icon(Icons.format_underlined),
                      onPressed: () => _wrapSelection('++'),
                    ),
                    IconButton(
                      tooltip: 'Font e dimensione', // TODO: l10n
                      icon: const Icon(Icons.font_download_outlined),
                      onPressed: _pickFont,
                    ),
                    IconButton(
                      tooltip: 'Colore testo', // TODO: l10n
                      icon: const Icon(Icons.format_color_text),
                      onPressed: _pickColor,
                    ),
                    IconButton(
                      tooltip: l10n.templateDocMessageCustom46,
                      icon: const Icon(Icons.format_list_bulleted),
                      onPressed: () => _prefixLine('- '),
                    ),
                  ],
                ),
                TextFormField(
                  controller: _testoC,
                  onChanged: (_) => setState(() {}),
                  minLines: 14,
                  maxLines: 30,
                  decoration: InputDecoration(
                    alignLabelWithHint: true,
                    border: const OutlineInputBorder(),
                    helperText: l10n.templateDocMessageCustom53,
                    helperMaxLines: 3,
                  ),
                ),

                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.templateDocMessageCustom47,
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                    SizedBox(
                      width: 200,
                      child: TextField(
                        controller: _varWidthC,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                        decoration: const InputDecoration(
                          isDense: true,
                          border: OutlineInputBorder(),
                          labelText: 'Larghezza fissa (caratteri)', // TODO: l10n
                          helperText: 'Vuoto = larghezza libera', // TODO: l10n
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: TemplateDocPlaceholders.keys
                      .map((k) => ActionChip(
                            label: Text('<<$k>>'),
                            onPressed: () => _insertPlaceholder(k),
                          ))
                      .toList(),
                ),

                const SizedBox(height: 12),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _importTxt,
                      icon: const Icon(Icons.upload_file),
                      label: Text(l10n.templateDocMessageCustom34),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: _testoC.text.trim().isEmpty || _previewing
                          ? null
                          : _preview,
                      icon: _previewing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.picture_as_pdf),
                      label: Text(l10n.templateDocMessageCustom35),
                    ),
                  ],
                ),

                // ── STORICO ──
                if (_versions.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(l10n.templateDocMessageCustom40),
                    children: _versions
                        .map((v) => ListTile(
                              dense: true,
                              title: Text(
                                '${l10n.templateDocMessageCustom13} ${v.versione} · '
                                '${TemplateDocLabels.stato(l10n, v.stato)}',
                              ),
                              subtitle: Text(
                                DateFormat('dd/MM/yyyy HH:mm').format(v.createdAt.toLocal()),
                              ),
                              trailing: TextButton(
                                onPressed: () => _restore(v),
                                child: Text(l10n.templateDocMessageCustom41),
                              ),
                            ))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}