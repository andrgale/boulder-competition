import 'dart:typed_data';

/// Riga della vista v_template_doc_list.
class TemplateDocModel {
  final String id;
  final String codice;
  final String descrizione;
  final String tipo; // liberatoria | privacy | altro | tesseramento
  final bool attivo;
  final int? ultimaVersione;
  final String? ultimoStato; // bozza | pubblicato | archiviato
  final int? versionePubblicata;

  const TemplateDocModel({
    required this.id,
    required this.codice,
    required this.descrizione,
    required this.tipo,
    required this.attivo,
    this.ultimaVersione,
    this.ultimoStato,
    this.versionePubblicata,
  });

  factory TemplateDocModel.fromMap(Map<String, dynamic> m) => TemplateDocModel(
        id: m['id'] as String,
        codice: m['codice'] as String,
        descrizione: m['descrizione'] as String,
        tipo: m['tipo'] as String,
        attivo: m['attivo'] as bool,
        ultimaVersione: m['ultima_versione'] as int?,
        ultimoStato: m['ultimo_stato'] as String?,
        versionePubblicata: m['versione_pubblicata'] as int?,
      );
}

class TemplateDocVersionModel {
  final String id;
  final String templateId;
  final int versione;
  final String stato;
  final String testo;
  final List<String> logoPaths;
  final DateTime createdAt;

  const TemplateDocVersionModel({
    required this.id,
    required this.templateId,
    required this.versione,
    required this.stato,
    required this.testo,
    required this.logoPaths,
    required this.createdAt,
  });

  factory TemplateDocVersionModel.fromMap(Map<String, dynamic> m) =>
      TemplateDocVersionModel(
        id: m['id'] as String,
        templateId: m['template_id'] as String,
        versione: m['versione'] as int,
        stato: m['stato'] as String,
        testo: m['testo'] as String,
        logoPaths: ((m['logo_paths'] as List?) ?? const [])
            .map((e) => e as String)
            .toList(),
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}

/// Logo nel form: già salvato (path valorizzato) oppure appena scelto (path null).
class TemplateDocLogoItem {
  final String? path;
  final Uint8List bytes;
  final String extension; // 'png' | 'jpg'

  const TemplateDocLogoItem({
    this.path,
    required this.bytes,
    required this.extension,
  });

  bool get isNew => path == null;
  String get contentType => extension == 'png' ? 'image/png' : 'image/jpeg';
}