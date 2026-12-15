/// Riga della tabella `parametri_doc`: un documento (template_doc) da
/// produrre per una funzionalità (pagina Dart o edge function) e come
/// trattarlo.
class ParametriDocModel {
  final String id;
  final String paginaFunction;
  final String templateDocId;
  final bool crea;
  final bool allegaMail;
  final bool upload;
  final int ordine;
  final bool attivo;
  final String? note;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Dati del template collegato (join `template_doc`), solo in lettura.
  final String? templateCodice;
  final String? templateDescrizione;
  final bool? templateAttivo;

  const ParametriDocModel({
    required this.id,
    required this.paginaFunction,
    required this.templateDocId,
    this.crea = true,
    this.allegaMail = false,
    this.upload = false,
    this.ordine = 0,
    this.attivo = true,
    this.note,
    this.createdAt,
    this.updatedAt,
    this.templateCodice,
    this.templateDescrizione,
    this.templateAttivo,
  });

  /// Il documento va generato perché serve alla mail.
  bool get perMail => crea && allegaMail;

  /// Il documento va generato perché va caricato nell'archivio.
  bool get perUpload => crea && upload;

  /// Etichetta leggibile del template (codice - descrizione).
  String get templateLabel {
    final codice = templateCodice;
    final descrizione = templateDescrizione;
    if (codice == null) return templateDocId;
    if (descrizione == null || descrizione.isEmpty) return codice;
    return '$codice - $descrizione';
  }

  factory ParametriDocModel.fromMap(Map<String, dynamic> map) {
    final template = map['template_doc'];
    final templateMap = template is Map<String, dynamic> ? template : null;
    return ParametriDocModel(
      id: map['id'] as String,
      paginaFunction: map['pagina_function'] as String,
      templateDocId: map['template_doc_id'] as String,
      crea: map['crea'] as bool? ?? true,
      allegaMail: map['allega_mail'] as bool? ?? false,
      upload: map['upload'] as bool? ?? false,
      ordine: (map['ordine'] as num?)?.toInt() ?? 0,
      attivo: map['attivo'] as bool? ?? true,
      note: map['note'] as String?,
      createdAt: _parseDate(map['created_at']),
      updatedAt: _parseDate(map['updated_at']),
      templateCodice: templateMap?['codice'] as String?,
      templateDescrizione: templateMap?['descrizione'] as String?,
      templateAttivo: templateMap?['attivo'] as bool?,
    );
  }

  /// Valori scrivibili (insert/update). allega_mail e upload vengono forzati
  /// a false se crea è false, come richiesto dal vincolo a database.
  Map<String, dynamic> toWriteMap() => {
        'pagina_function': paginaFunction.trim(),
        'template_doc_id': templateDocId,
        'crea': crea,
        'allega_mail': crea && allegaMail,
        'upload': crea && upload,
        'ordine': ordine,
        'attivo': attivo,
        'note': (note == null || note!.trim().isEmpty) ? null : note!.trim(),
      };

  static DateTime? _parseDate(Object? value) =>
      value == null ? null : DateTime.tryParse(value.toString());
}
