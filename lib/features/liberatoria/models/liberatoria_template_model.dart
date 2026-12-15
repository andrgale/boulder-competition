import '../../template_doc/models/template_doc_model.dart';

/// Liberatoria della gara: versione pubblicata del template_doc (tipo
/// 'liberatoria') scelto in competitions.template_liberatoria_id.
///
/// [id] è l'id della versione (template_doc_version.id), salvato in
/// liberatorie_atleti.template_version_id: dice quale testo ha firmato
/// l'atleta anche se il template viene poi modificato.
class LiberatoriaTemplateModel {
  final String id;
  final String templateId;
  final int versione;
  final String testo;
  final List<String> logoPaths;
  final DateTime createdAt;

  LiberatoriaTemplateModel({
    required this.id,
    required this.templateId,
    required this.versione,
    required this.testo,
    this.logoPaths = const [],
    required this.createdAt,
  });

  factory LiberatoriaTemplateModel.fromVersion(TemplateDocVersionModel v) =>
      LiberatoriaTemplateModel(
        id: v.id,
        templateId: v.templateId,
        versione: v.versione,
        testo: v.testo,
        logoPaths: v.logoPaths,
        createdAt: v.createdAt,
      );
}
