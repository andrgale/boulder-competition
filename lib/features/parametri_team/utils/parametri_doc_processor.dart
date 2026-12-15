import 'dart:typed_data';

import '../../template_doc/data/template_doc_service.dart';
import '../../template_doc/models/template_doc_model.dart';
import '../data/parametri_doc_service.dart';
import '../models/parametri_doc_model.dart';

/// PDF prodotto da una riga di `parametri_doc`.
class GeneratedParametriDoc {
  const GeneratedParametriDoc({
    required this.config,
    required this.filename,
    required this.bytes,
  });

  final ParametriDocModel config;
  final String filename;
  final Uint8List bytes;
}

/// Riga che non è stato possibile trasformare in PDF.
class ParametriDocFailure {
  const ParametriDocFailure({
    required this.config,
    required this.error,
    this.notPublished = false,
  });

  final ParametriDocModel config;
  final Object error;

  /// Il template non ha una versione pubblicata (o non è attivo).
  final bool notPublished;
}

class ParametriDocGenerationResult {
  const ParametriDocGenerationResult({
    required this.documents,
    required this.failures,
  });

  final List<GeneratedParametriDoc> documents;
  final List<ParametriDocFailure> failures;

  List<GeneratedParametriDoc> get forMail =>
      documents.where((doc) => doc.config.perMail).toList();

  List<GeneratedParametriDoc> get forUpload =>
      documents.where((doc) => doc.config.perUpload).toList();

  /// Almeno un documento destinato alla mail non è stato generato.
  bool get mailIncomplete =>
      failures.any((failure) => failure.config.perMail);
}

/// Motore generico: legge la configurazione di una funzionalità e genera
/// i PDF dai template pubblicati. Cosa fare dei PDF (upload, mail) lo decide
/// la pagina chiamante in base ai flag di ogni riga.
///
/// Uso tipico:
/// ```dart
/// final configs = await processor.loadConfig(ParametriDocFunctions.x);
/// final result = await processor.generate(
///   configs: configs.where((c) => c.perUpload || c.perMail).toList(),
///   values: placeholders,
///   filenameSuffix: 'Rossi_Mario',
/// );
/// ```
class ParametriDocProcessor {
  ParametriDocProcessor({
    ParametriDocService? parametriDocService,
    TemplateDocService? templateDocService,
  })  : _parametriDocService = parametriDocService ?? ParametriDocService(),
        _templateDocService = templateDocService ?? TemplateDocService();

  final ParametriDocService _parametriDocService;
  final TemplateDocService _templateDocService;

  /// Versioni pubblicate già lette (per id template): nelle elaborazioni
  /// massive lo stesso template serve per ogni socio.
  final _versions = <String, Future<TemplateDocVersionModel?>>{};

  Future<TemplateDocVersionModel?> _publishedVersion(String templateId) {
    final cached = _versions[templateId];
    if (cached != null) return cached;
    final future = _templateDocService.getPublishedByTemplateId(templateId);
    _versions[templateId] = future;
    // Un errore di lettura non resta in cache: il socio successivo riprova.
    future.catchError((Object _) {
      _versions.remove(templateId);
      return null;
    });
    return future;
  }

  /// Righe attive (con crea = true) della funzionalità.
  Future<List<ParametriDocModel>> loadConfig(String paginaFunction) async {
    final rows = await _parametriDocService.getActiveByFunction(paginaFunction);
    return rows.where((row) => row.crea).toList();
  }

  /// Genera un PDF per ogni riga. Gli errori non interrompono le altre righe.
  Future<ParametriDocGenerationResult> generate({
    required List<ParametriDocModel> configs,
    required Map<String, String> values,
    required String filenameSuffix,
  }) async {
    final documents = <GeneratedParametriDoc>[];
    final failures = <ParametriDocFailure>[];

    for (final config in configs.where((row) => row.crea)) {
      try {
        final version = config.templateAttivo == false
            ? null
            : await _publishedVersion(config.templateDocId);
        if (version == null) {
          failures.add(
            ParametriDocFailure(
              config: config,
              error: StateError('TEMPLATE_NOT_PUBLISHED'),
              notPublished: true,
            ),
          );
          continue;
        }
        final bytes = await _templateDocService.buildPdfFromVersion(
          version: version,
          values: values,
        );
        documents.add(
          GeneratedParametriDoc(
            config: config,
            filename: buildFilename(config, filenameSuffix),
            bytes: bytes,
          ),
        );
      } catch (error) {
        failures.add(ParametriDocFailure(config: config, error: error));
      }
    }

    return ParametriDocGenerationResult(
      documents: documents,
      failures: failures,
    );
  }

  static String _safeFilePart(String value) =>
      value.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');

  /// `<CODICE_TEMPLATE>_<suffisso>.pdf`
  static String buildFilename(ParametriDocModel config, String suffix) {
    final base = _safeFilePart(config.templateCodice ?? config.templateDocId);
    final tail = _safeFilePart(suffix);
    return tail.isEmpty ? '$base.pdf' : '${base}_$tail.pdf';
  }
}
