import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/base_page.dart';
import '../../template_doc/data/template_doc_service.dart';
import '../../template_doc/models/template_doc_model.dart';
import '../data/parametri_doc_functions.dart';
import '../data/parametri_doc_service.dart';
import '../models/parametri_doc_model.dart';

/// Creazione / modifica di una riga di `parametri_doc`
/// (rotte /parametri-doc/new e /parametri-doc/edit/:id).
class ParametriDocFormPage extends StatefulWidget {
  const ParametriDocFormPage({super.key, this.parametriDocId});

  final String? parametriDocId;

  @override
  State<ParametriDocFormPage> createState() => _ParametriDocFormPageState();
}

class _ParametriDocFormPageState extends State<ParametriDocFormPage> {
  final service = ParametriDocService();
  final templateService = TemplateDocService();
  final formKey = GlobalKey<FormState>();
  final functionController = TextEditingController();
  final functionFocusNode = FocusNode();
  final orderController = TextEditingController(text: '0');
  final noteController = TextEditingController();

  ParametriDocModel? original;
  List<TemplateDocModel> templates = [];
  String? templateDocId;
  bool crea = true;
  bool allegaMail = false;
  bool upload = false;
  bool attivo = true;
  bool loading = true;
  bool saving = false;

  bool get isEdit => widget.parametriDocId != null;

  bool get _uploadSupported =>
      ParametriDocFunctions.supportsUpload(functionController.text.trim());
  AppLocalizations get l10n => AppLocalizations.of(context)!;

  @override
  void initState() {
    super.initState();
    // Aggiorna lo switch "Carica" quando cambia la funzionalità.
    functionController.addListener(_onFunctionChanged);
    _load();
  }

  void _onFunctionChanged() {
    if (!mounted) return;
    setState(() {
      if (!_uploadSupported) upload = false;
    });
  }

  @override
  void dispose() {
    functionController.removeListener(_onFunctionChanged);
    functionController.dispose();
    functionFocusNode.dispose();
    orderController.dispose();
    noteController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final selectable = await templateService.listSelectable();
      ParametriDocModel? row;
      if (isEdit) {
        row = await service.getParametriDocById(widget.parametriDocId!);
        if (!mounted) return;
        if (row == null) {
          _showMessage(l10n.parametriDocMessageCustom32);
          Navigator.pop(context);
          return;
        }
      }
      if (!mounted) return;
      // Fuori da setState: il listener del controller chiama setState.
      if (row != null) functionController.text = row.paginaFunction;
      setState(() {
        templates = selectable;
        final current = row;
        if (current != null) {
          original = current;
          templateDocId = current.templateDocId;
          crea = current.crea;
          allegaMail = current.allegaMail;
          upload = current.upload && _uploadSupported;
          attivo = current.attivo;
          orderController.text = current.ordine.toString();
          noteController.text = current.note ?? '';
          // Il template salvato potrebbe non essere più selezionabile
          // (disattivato o senza versione pubblicata): lo mantengo in lista.
          if (!templates.any((t) => t.id == current.templateDocId)) {
            templates = [
              TemplateDocModel(
                id: current.templateDocId,
                codice: current.templateCodice ?? current.templateDocId,
                descrizione: current.templateDescrizione ?? '',
                tipo: '',
                attivo: current.templateAttivo ?? false,
              ),
              ...templates,
            ];
          }
        }
        loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => loading = false);
      _showMessage(l10n.parametriDocMessageCustom40(error.toString()));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String? _requiredValidator(String? value) =>
      value == null || value.trim().isEmpty
      ? l10n.parametriDocMessageCustom20
      : null;

  String? _validateFunction(String? value) {
    final required = _requiredValidator(value);
    if (required != null) return required;
    if (!ParametriDocFunctions.keyPattern.hasMatch(value!.trim())) {
      return l10n.parametriDocMessageCustom22;
    }
    return null;
  }

  String? _validateOrder(String? value) {
    final required = _requiredValidator(value);
    if (required != null) return required;
    final number = int.tryParse(value!.trim());
    if (number == null || number < 0) return l10n.parametriDocMessageCustom38;
    return null;
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      final value = ParametriDocModel(
        id: original?.id ?? '',
        paginaFunction: functionController.text.trim(),
        templateDocId: templateDocId!,
        crea: crea,
        allegaMail: crea && allegaMail,
        upload: crea && upload && _uploadSupported,
        ordine: int.parse(orderController.text.trim()),
        attivo: attivo,
        note: noteController.text,
      );
      if (isEdit) {
        await service.updateParametriDoc(value);
      } else {
        await service.insertParametriDoc(value);
      }
      if (!mounted) return;
      _showMessage(l10n.parametriDocMessageCustom29);
      Navigator.pop(context, true);
    } on ParametriDocDuplicateException {
      if (!mounted) return;
      _showMessage(l10n.parametriDocMessageCustom31);
    } catch (error) {
      if (!mounted) return;
      _showMessage(l10n.parametriDocMessageCustom30(error.toString()));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  String _templateLabel(TemplateDocModel template) =>
      template.descrizione.isEmpty
      ? template.codice
      : '${template.codice} - ${template.descrizione}';

  Widget _buildFunctionField() {
    return RawAutocomplete<ParametriDocFunction>(
      textEditingController: functionController,
      focusNode: functionFocusNode,
      displayStringForOption: (option) => option.key,
      optionsBuilder: (value) {
        final query = value.text.trim().toLowerCase();
        return ParametriDocFunctions.withDocuments.where(
          (option) =>
              query.isEmpty ||
              option.key.contains(query) ||
              option.label(l10n).toLowerCase().contains(query),
        );
      },
      fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
          TextFormField(
            controller: controller,
            focusNode: focusNode,
            decoration: InputDecoration(
              labelText: l10n.parametriDocMessageCustom3,
              helperText: l10n.parametriDocMessageCustom21,
              helperMaxLines: 2,
              suffixIcon: const Icon(Icons.arrow_drop_down),
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[a-z0-9_.\-]')),
            ],
            onFieldSubmitted: (_) => onSubmitted(),
            validator: _validateFunction,
          ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 4,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240, maxWidth: 480),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final option in options)
                  ListTile(
                    title: Text(option.label(l10n)),
                    subtitle: Text(option.key),
                    onTap: () => onSelected(option),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BasePage(
      showBackButton: true,
      title: isEdit
          ? l10n.parametriDocMessageCustom17
          : l10n.parametriDocMessageCustom16,
      actions: [
        FilledButton.icon(
          onPressed: saving || loading ? null : save,
          icon: saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save),
          label: Text(
            saving
                ? l10n.parametriDocMessageCustom19
                : l10n.parametriDocMessageCustom18,
          ),
        ),
      ],
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFunctionField(),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          initialValue: templateDocId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: l10n.parametriDocMessageCustom4,
                            hintText: l10n.parametriDocMessageCustom23,
                            helperText: templates.isEmpty
                                ? l10n.parametriDocMessageCustom24
                                : null,
                          ),
                          items: [
                            for (final template in templates)
                              DropdownMenuItem(
                                value: template.id,
                                child: Text(
                                  _templateLabel(template),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: saving
                              ? null
                              : (value) =>
                                    setState(() => templateDocId = value),
                          validator: (value) => value == null
                              ? l10n.parametriDocMessageCustom20
                              : null,
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.parametriDocMessageCustom5),
                          subtitle: Text(l10n.parametriDocMessageCustom25),
                          value: crea,
                          onChanged: saving
                              ? null
                              : (value) => setState(() {
                                  crea = value;
                                  // Senza PDF non c'è nulla da allegare o caricare.
                                  if (!value) {
                                    allegaMail = false;
                                    upload = false;
                                  }
                                }),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.parametriDocMessageCustom6),
                          subtitle: Text(l10n.parametriDocMessageCustom26),
                          value: allegaMail,
                          onChanged: saving || !crea
                              ? null
                              : (value) => setState(() => allegaMail = value),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.parametriDocMessageCustom7),
                          subtitle: Text(
                            _uploadSupported
                                ? l10n.parametriDocMessageCustom27
                                : l10n.parametriDocMessageCustom43,
                          ),
                          value: upload,
                          onChanged: saving || !crea || !_uploadSupported
                              ? null
                              : (value) => setState(() => upload = value),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.parametriDocMessageCustom9),
                          subtitle: Text(l10n.parametriDocMessageCustom39),
                          value: attivo,
                          onChanged: saving
                              ? null
                              : (value) => setState(() => attivo = value),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: orderController,
                          decoration: InputDecoration(
                            labelText: l10n.parametriDocMessageCustom8,
                          ),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          validator: _validateOrder,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: noteController,
                          decoration: InputDecoration(
                            labelText: l10n.parametriDocMessageCustom28,
                          ),
                          minLines: 2,
                          maxLines: 4,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
