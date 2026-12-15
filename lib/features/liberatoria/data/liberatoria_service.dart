import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../template_doc/data/template_doc_service.dart';
import '../models/liberatoria_atleta_model.dart';
import '../models/liberatoria_template_model.dart';

/// Liberatorie della gara.
///
/// Il testo e i loghi sono un template documento (template_doc di tipo
/// 'liberatoria') scelto nella gara (competitions.template_liberatoria_id):
/// si gestiscono in Amministrazione › Template documenti e si usa la versione
/// pubblicata. Qui restano le liberatorie degli atleti (liberatorie_atleti) e
/// i PDF firmati.
class LiberatoriaService {
  final supabase = Supabase.instance.client;

  static const String signedBucket = 'liberatorie-firmate';

  final _templateDocService = TemplateDocService();

  /// Versione pubblicata del template della gara; null se la gara non ha un
  /// template o il template non ha una versione pubblicata.
  Future<LiberatoriaTemplateModel?> getLatestTemplate(
    String competitionId,
  ) async {
    final competition = await supabase
        .from('competitions')
        .select('template_liberatoria_id')
        .eq('id', competitionId)
        .maybeSingle();
    final templateId = competition?['template_liberatoria_id'] as String?;
    if (templateId == null) return null;
    final version =
        await _templateDocService.getPublishedByTemplateId(templateId);
    return version == null
        ? null
        : LiberatoriaTemplateModel.fromVersion(version);
  }

  Future<Uint8List> downloadLogo(String path) =>
      _templateDocService.downloadLogo(path);

  Stream<List<LiberatoriaAtletaModel>> watchByCompetition(String competitionId) {
    return supabase
        .from('liberatorie_atleti')
        .stream(primaryKey: ['id'])
        .eq('competition_id', competitionId)
        .handleError((e) => debugPrint('Liberatorie stream error (ignorato): $e'))
        .map((rows) => rows.map(LiberatoriaAtletaModel.fromMap).toList());
  }

  Future<String?> _currentProfileId() async {
    final user = supabase.auth.currentUser;
    if (user == null) return null;
    final p = await supabase
        .from('profiles')
        .select('id')
        .eq('auth_user_id', user.id)
        .maybeSingle();
    return p?['id'] as String?;
  }

  /// Cartacea: crea il record (stampata) o aggiorna lo stato.
  /// Restituisce l'id del record.
  Future<String> setPaperState({
    required String competitionId,
    required String registrationId,
    required String templateId,
    required String stato,
    String? existingId,
  }) async {
    final operatore = await _currentProfileId();
    final firmatoIl =
        stato == 'consegnata' ? DateTime.now().toUtc().toIso8601String() : null;

    if (existingId == null || existingId.isEmpty) {
      final row = await supabase
          .from('liberatorie_atleti')
          .insert({
            'competition_id': competitionId,
            'registration_id': registrationId,
            'template_version_id': templateId,
            'modalita': 'cartacea',
            'stato': stato,
            'firmato_il': firmatoIl,
            'operatore_id': operatore,
          })
          .select('id')
          .single();
      return row['id'] as String;
    }

    await supabase.from('liberatorie_atleti').update({
      'stato': stato,
      'firmato_il': firmatoIl,
      'operatore_id': operatore,
    }).eq('id', existingId);
    return existingId;
  }
  
  /// Digitale: upload PDF (nome univoco, mai sovrascritto) + record.
  Future<void> saveSigned({
    required String competitionId,
    required String registrationId,
    required String templateId,
    required Uint8List pdfBytes,
    required String hash,
    String? tutoreNome,
  }) async {
    final path =
        '$competitionId/$registrationId-${DateTime.now().millisecondsSinceEpoch}.pdf';

    await supabase.storage.from(signedBucket).uploadBinary(
          path,
          pdfBytes,
          fileOptions: const FileOptions(
            contentType: 'application/pdf',
            upsert: false,
          ),
        );

    await supabase.from('liberatorie_atleti').insert({
      'competition_id': competitionId,
      'registration_id': registrationId,
      'template_version_id': templateId,
      'modalita': 'digitale',
      'stato': 'firmata',
      'pdf_path': path,
      'hash_sha256': hash,
      'tutore_nome': tutoreNome,
      'firmato_il': DateTime.now().toUtc().toIso8601String(),
      'operatore_id': await _currentProfileId(),
    });
  }

  Future<Uint8List> downloadSigned(String path) {
    return supabase.storage.from(signedBucket).download(path);
  }
}
