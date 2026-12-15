import 'dart:typed_data';

import '../../template_doc/utils/template_doc_pdf_builder.dart';

/// PDF della liberatoria: stesso motore dei template documenti (formattazione,
/// font, colori, variabili `<<chiave>>`), con il blocco data + firma.
class LiberatoriaPdfBuilder {
  /// [signaturePng] null = versione cartacea (riga vuota per la firma).
  static Future<Uint8List> build({
    required String testo,
    required List<Uint8List> logos,
    required Map<String, String> values,
    required String signerLabel,
    Uint8List? signaturePng,
  }) => TemplateDocPdfBuilder.build(
    testo: testo,
    logos: logos,
    values: values,
    signerLabel: signerLabel,
    signaturePng: signaturePng,
  );
}
