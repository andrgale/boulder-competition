import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/base_page.dart';
import '../../email/data/email_template_repository.dart';
import '../../email/models/email_template_model.dart';
import '../data/parametri_doc_functions.dart';
import '../data/parametri_mail_service.dart';
import '../models/parametri_mail_model.dart';

/// Creazione / modifica di una riga di `parametri_mail`
/// (rotte /parametri-mail/new e /parametri-mail/edit/:id).
class ParametriMailFormPage extends StatefulWidget {
  const ParametriMailFormPage({super.key, this.parametriMailId});

  final String? parametriMailId;

  @override
  State<ParametriMailFormPage> createState() => _ParametriMailFormPageState();
}

/// Voce della tendina dei template mail.
class _TemplateOption {
  const _TemplateOption({
    required this.id,
    required this.code,
    required this.language,
    required this.version,
    required this.active,
    this.description,
  });

  factory _TemplateOption.fromModel(EmailTemplateModel model) =>
      _TemplateOption(
        id: model.id,
        code: model.templateCode,
        language: model.language,
        version: model.version,
        active: model.status == 'active',
        description: model.description,
      );

  final String id;
  final String code;
  final String language;
  final int? version;
  final bool active;
  final String? description;
}

class _ParametriMailFormPageState extends State<ParametriMailFormPage> {
  final service = ParametriMailService();
  final templateRepository = EmailTemplateRepository();
  final formKey = GlobalKey<FormState>();
  final functionController = TextEditingController();
  final functionFocusNode = FocusNode();
  final orderController = TextEditingController(text: '0');
  final noteController = TextEditingController();

  ParametriMailModel? original;
  List<_TemplateOption> templates = [];
  String? templateMailId;
  bool sendMail = true;
  bool attivo = true;
  bool loading = true;
  bool saving = false;

  bool get isEdit => widget.parametriMailId != null;
  AppLocalizations get l10n => AppLocalizations.of(context)!;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    functionController.dispose();
    functionFocusNode.dispose();
    orderController.dispose();
    noteController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      // La mail viene inviata per codice e la edge function usa la versione
      // attiva: in tendina basta la versione attiva di ogni template.
      final all = await templateRepository.listTemplates();
      final options = all
          .where((template) => template.status == 'active')
          .map(_TemplateOption.fromModel)
          .toList();

      ParametriMailModel? row;
      if (isEdit) {
        row = await service.getParametriMailById(widget.parametriMailId!);
        if (!mounted) return;
        if (row == null) {
          _showMessage(l10n.parametriMailMessageCustom27);
          Navigator.pop(context);
          return;
        }
      }
      if (!mounted) return;
      setState(() {
        templates = options;
        final current = row;
        if (current != null) {
          original = current;
          functionController.text = current.paginaFunction;
          templateMailId = current.templateMailId;
          sendMail = current.sendMail;
          attivo = current.attivo;
          orderController.text = current.ordine.toString();
          noteController.text = current.note ?? '';
          // Il template salvato può essere una versione non più attiva:
          // lo mantengo in lista per non perdere la selezione.
          if (!templates.any((t) => t.id == current.templateMailId)) {
            templates = [
              _TemplateOption(
                id: current.templateMailId,
                code: current.templateCode ?? current.templateMailId,
                language: current.templateLanguage ?? '',
                version: current.templateVersion,
                active: current.templateStatus == 'active',
                description: current.templateDescription,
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
      _showMessage(l10n.parametriMailMessageCustom29(error.toString()));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String? _requiredValidator(String? value) =>
      value == null || value.trim().isEmpty
      ? l10n.parametriMailMessageCustom18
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
    if (number == null || number < 0) return l10n.parametriMailMessageCustom28;
    return null;
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      final value = ParametriMailModel(
        id: original?.id ?? '',
        paginaFunction: functionController.text.trim(),
        templateMailId: templateMailId!,
        sendMail: sendMail,
        ordine: int.parse(orderController.text.trim()),
        attivo: attivo,
        note: noteController.text,
      );
      if (isEdit) {
        await service.updateParametriMail(value);
      } else {
        await service.insertParametriMail(value);
      }
      if (!mounted) return;
      _showMessage(l10n.parametriMailMessageCustom24);
      Navigator.pop(context, true);
    } on ParametriMailDuplicateException {
      if (!mounted) return;
      _showMessage(l10n.parametriMailMessageCustom26);
    } catch (error) {
      if (!mounted) return;
      _showMessage(l10n.parametriMailMessageCustom25(error.toString()));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  String _templateLabel(_TemplateOption template) {
    final parts = [
      template.code,
      if (template.language.isNotEmpty) template.language,
      if (template.version != null) 'v${template.version}',
    ];
    var label = parts.join(' · ');
    final description = template.description;
    if (description != null && description.isNotEmpty) {
      label = '$label - $description';
    }
    if (!template.active) label = '$label (${l10n.parametriMailMessageCustom32})';
    return label;
  }

  Widget _buildFunctionField() {
    return RawAutocomplete<ParametriDocFunction>(
      textEditingController: functionController,
      focusNode: functionFocusNode,
      displayStringForOption: (option) => option.key,
      optionsBuilder: (value) {
        final query = value.text.trim().toLowerCase();
        return ParametriDocFunctions.withMail.where(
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
              labelText: l10n.parametriMailMessageCustom3,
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
          ? l10n.parametriMailMessageCustom15
          : l10n.parametriMailMessageCustom14,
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
                ? l10n.parametriMailMessageCustom17
                : l10n.parametriMailMessageCustom16,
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
                          initialValue: templateMailId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: l10n.parametriMailMessageCustom4,
                            hintText: l10n.parametriMailMessageCustom19,
                            helperText: templates.isEmpty
                                ? l10n.parametriMailMessageCustom20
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
                                    setState(() => templateMailId = value),
                          validator: (value) => value == null
                              ? l10n.parametriMailMessageCustom18
                              : null,
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.parametriMailMessageCustom5),
                          subtitle: Text(l10n.parametriMailMessageCustom21),
                          value: sendMail,
                          onChanged: saving
                              ? null
                              : (value) => setState(() => sendMail = value),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.parametriMailMessageCustom7),
                          subtitle: Text(l10n.parametriMailMessageCustom22),
                          value: attivo,
                          onChanged: saving
                              ? null
                              : (value) => setState(() => attivo = value),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: orderController,
                          decoration: InputDecoration(
                            labelText: l10n.parametriMailMessageCustom6,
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
                            labelText: l10n.parametriMailMessageCustom23,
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
