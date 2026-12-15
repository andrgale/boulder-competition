import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../utils/email_button_html.dart';

/// Esito della finestra del bottone: nuovi dati oppure eliminazione.
class EmailButtonDialogResult {
  const EmailButtonDialogResult.save(EmailButtonData this.data)
    : delete = false;
  const EmailButtonDialogResult.delete() : data = null, delete = true;

  final EmailButtonData? data;
  final bool delete;
}

/// Finestra "Inserisci bottone" / "Modifica bottone": testo, link fisso
/// https:// (controllato subito) e colore.
Future<EmailButtonDialogResult?> showEmailButtonDialog(
  BuildContext context, {
  EmailButtonData? current,
}) => showDialog<EmailButtonDialogResult>(
  context: context,
  builder: (_) => _EmailButtonDialog(current: current),
);

class _EmailButtonDialog extends StatefulWidget {
  const _EmailButtonDialog({this.current});

  final EmailButtonData? current;

  @override
  State<_EmailButtonDialog> createState() => _EmailButtonDialogState();
}

class _EmailButtonDialogState extends State<_EmailButtonDialog> {
  /// Colori proposti: il primo è quello dell'app.
  static const _palette = [
    EmailButtonData.kDefaultColor,
    '#2E7D32',
    '#C62828',
    '#EF6C00',
    '#6A1B9A',
    '#455A64',
    '#212121',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _text;
  late final TextEditingController _url;
  late String _color;

  bool get _isEdit => widget.current != null;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: widget.current?.text ?? '');
    _url = TextEditingController(text: widget.current?.url ?? 'https://');
    _color = EmailButtonData.normalizeColor(widget.current?.color);
  }

  @override
  void dispose() {
    _text.dispose();
    _url.dispose();
    super.dispose();
  }

  static Color _toColor(String hex) =>
      Color(int.parse('FF${hex.substring(1)}', radix: 16));

  void _confirm() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      EmailButtonDialogResult.save(
        EmailButtonData(
          text: _text.text.trim(),
          url: _url.text.trim(),
          color: _color,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(
        _isEdit ? l10n.emailMessageCustom73 : l10n.emailMessageCustom72,
      ), // 'Modifica bottone' / 'Nuovo bottone'
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _text,
                  autofocus: !_isEdit,
                  decoration: InputDecoration(
                    labelText: l10n.emailMessageCustom74, // 'Testo del bottone'
                  ),
                  maxLength: 60,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? l10n.emailMessageCustom80 // 'Campo obbligatorio'
                      : null,
                ),
                TextFormField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: l10n.emailMessageCustom75, // 'Link da aprire al clic'
                    helperText: l10n.emailMessageCustom76,
                    helperMaxLines: 2,
                  ),
                  // Controllo subito: lo stesso filtro dell'invio scarta i
                  // link che non sono https://.
                  validator: (value) =>
                      EmailLinkRules.isValidButtonUrl(value ?? '')
                      ? null
                      : l10n.emailMessageCustom76,
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.emailMessageCustom77, // 'Colore'
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final hex in _palette)
                      InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() => _color = hex),
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: _toColor(hex),
                          child: _color == hex
                              ? const Icon(
                                  Icons.check,
                                  size: 18,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                // Anteprima del bottone.
                Center(
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _text,
                    builder: (_, value, _) => EmailButtonPreview(
                      text: value.text.trim().isEmpty
                          ? l10n.emailMessageCustom74
                          : value.text.trim(),
                      color: _toColor(_color),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        if (_isEdit)
          TextButton(
            onPressed: () => Navigator.pop(
              context,
              const EmailButtonDialogResult.delete(),
            ),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(l10n.emailMessageCustom78), // 'Elimina bottone'
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.emailMessageCustom8), // 'Annulla'
        ),
        FilledButton(
          onPressed: _confirm,
          child: Text(l10n.emailMessageCustom63), // 'Conferma'
        ),
      ],
    );
  }
}

/// Aspetto del bottone, uguale nell'editor e nell'anteprima della finestra.
class EmailButtonPreview extends StatelessWidget {
  const EmailButtonPreview({
    super.key,
    required this.text,
    required this.color,
  });

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}
