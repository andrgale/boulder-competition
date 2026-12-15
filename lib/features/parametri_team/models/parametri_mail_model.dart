/// Riga della tabella `parametri_mail`: una mail (email_templates) da
/// inviare per una funzionalità (pagina Dart o edge function).
class ParametriMailModel {
  final String id;
  final String paginaFunction;
  final String templateMailId;
  final bool sendMail;
  final int ordine;
  final bool attivo;
  final String? note;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Dati del template collegato (join `email_templates`), solo in lettura.
  final String? templateCode;
  final String? templateLanguage;
  final int? templateVersion;
  final String? templateStatus;
  final String? templateDescription;

  const ParametriMailModel({
    required this.id,
    required this.paginaFunction,
    required this.templateMailId,
    this.sendMail = true,
    this.ordine = 0,
    this.attivo = true,
    this.note,
    this.createdAt,
    this.updatedAt,
    this.templateCode,
    this.templateLanguage,
    this.templateVersion,
    this.templateStatus,
    this.templateDescription,
  });

  /// La riga va eseguita: attiva e con invio abilitato.
  bool get toSend => attivo && sendMail;

  /// Etichetta leggibile del template (codice · lingua - descrizione).
  String get templateLabel {
    final code = templateCode;
    if (code == null) return templateMailId;
    final language = templateLanguage;
    final head = language == null || language.isEmpty ? code : '$code · $language';
    final description = templateDescription;
    return description == null || description.isEmpty
        ? head
        : '$head - $description';
  }

  factory ParametriMailModel.fromMap(Map<String, dynamic> map) {
    final template = map['email_templates'];
    final templateMap = template is Map<String, dynamic> ? template : null;
    return ParametriMailModel(
      id: map['id'] as String,
      paginaFunction: map['pagina_function'] as String,
      templateMailId: map['template_mail_id'] as String,
      sendMail: map['send_mail'] as bool? ?? true,
      ordine: (map['ordine'] as num?)?.toInt() ?? 0,
      attivo: map['attivo'] as bool? ?? true,
      note: map['note'] as String?,
      createdAt: _parseDate(map['created_at']),
      updatedAt: _parseDate(map['updated_at']),
      templateCode: templateMap?['template_code'] as String?,
      templateLanguage: templateMap?['language'] as String?,
      templateVersion: (templateMap?['version'] as num?)?.toInt(),
      templateStatus: templateMap?['status'] as String?,
      templateDescription: templateMap?['description'] as String?,
    );
  }

  Map<String, dynamic> toWriteMap() => {
        'pagina_function': paginaFunction.trim(),
        'template_mail_id': templateMailId,
        'send_mail': sendMail,
        'ordine': ordine,
        'attivo': attivo,
        'note': (note == null || note!.trim().isEmpty) ? null : note!.trim(),
      };

  static DateTime? _parseDate(Object? value) =>
      value == null ? null : DateTime.tryParse(value.toString());
}
