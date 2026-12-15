import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/template_doc_model.dart';
import '../utils/template_doc_pdf_builder.dart';

class TemplateDocService {
  final _db = Supabase.instance.client;

  static const String logosBucket = 'template-doc-logos';

  // ── LETTURA ────────────────────────────────────────────
  Future<List<TemplateDocModel>> list() async {
    final rows = await _db.from('v_template_doc_list').select().order('codice');
    return rows.map<TemplateDocModel>(TemplateDocModel.fromMap).toList();
  }

  Future<TemplateDocModel?> getById(String id) async {
    final row =
        await _db.from('v_template_doc_list').select().eq('id', id).maybeSingle();
    return row == null ? null : TemplateDocModel.fromMap(row);
  }

  Future<List<TemplateDocVersionModel>> getVersions(String templateId) async {
    final rows = await _db
        .from('template_doc_version')
        .select()
        .eq('template_id', templateId)
        .order('versione', ascending: false);
    return rows
        .map<TemplateDocVersionModel>(TemplateDocVersionModel.fromMap)
        .toList();
  }

  /// Versione pubblicata di un template attivo, cercato per codice.
  Future<TemplateDocVersionModel?> getPublishedByCode(String codice) async {
    final row = await _db
        .from('template_doc_version')
        .select('*, template_doc!inner(codice, attivo)')
        .eq('template_doc.codice', codice)
        .eq('template_doc.attivo', true)
        .eq('stato', 'pubblicato')
        .maybeSingle();
    return row == null ? null : TemplateDocVersionModel.fromMap(row);
  }

  /// Prefisso dei loghi delle vecchie liberatorie per gara, rimasti nel
  /// bucket liberatoria-logos: la migrazione a template_doc li ha copiati in
  /// logo_paths come `liberatoria-logos/<path>`. I loghi nuovi stanno in
  /// [logosBucket] con path 'logos/...'.
  static const String legacyLiberatoriaPrefix = 'liberatoria-logos/';

  Future<Uint8List> downloadLogo(String path) {
    if (path.startsWith(legacyLiberatoriaPrefix)) {
      return _db.storage
          .from('liberatoria-logos')
          .download(path.substring(legacyLiberatoriaPrefix.length));
    }
    return _db.storage.from(logosBucket).download(path);
  }

  // ── SCRITTURA ──────────────────────────────────────────
  /// Salva template + versione in transazione (RPC). Restituisce l'id versione.
  /// Lancia 'TEMPLATE_CODE_DUPLICATE' se il codice esiste già.
  Future<String> save({
    String? templateId,
    required String codice,
    required String descrizione,
    required String tipo,
    required bool attivo,
    required String testo,
    required List<TemplateDocLogoItem> logos,
    bool publish = false,
  }) async {
    // 1. upload dei soli loghi nuovi (nomi univoci, mai sovrascritti)
    final uploaded = <String>[];
    final paths = <String>[];
    try {
      for (final l in logos) {
        if (l.isNew) {
          final p = 'logos/${DateTime.now().microsecondsSinceEpoch}.${l.extension}';
          await _db.storage.from(logosBucket).uploadBinary(
                p,
                l.bytes,
                fileOptions: FileOptions(contentType: l.contentType, upsert: false),
              );
          uploaded.add(p);
          paths.add(p);
        } else {
          paths.add(l.path!);
        }
      }

      // 2. salvataggio atomico
      final id = await _db.rpc('template_doc_save', params: {
        'p_template_id': templateId,
        'p_codice': codice,
        'p_descrizione': descrizione,
        'p_tipo': tipo,
        'p_attivo': attivo,
        'p_testo': testo,
        'p_logo_paths': paths,
        'p_publish': publish,
      });
      return id as String;
    } catch (e) {
      // rollback best-effort dei loghi appena caricati
      if (uploaded.isNotEmpty) {
        try {
          await _db.storage.from(logosBucket).remove(uploaded);
        } catch (_) {}
      }
      rethrow;
    }
  }

  /// [ref] può essere l'id (uuid) del template oppure il suo codice.
  Future<TemplateDocVersionModel?> getPublishedByRef(String ref) {
    final r = ref.trim();
    final isUuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(r);
    return isUuid ? getPublishedByTemplateId(r) : getPublishedByCode(r);
  }

  /// Duplica un template attivo (RPC template_doc_duplicate): nuovo codice e
  /// descrizione, stessi tipo/testo/loghi, versione 1 in bozza.
  /// Restituisce l'id del nuovo template.
  /// Lancia 'TEMPLATE_CODE_DUPLICATE' se il codice esiste già.
  Future<String> duplicate({
    required String sourceTemplateId,
    required String codice,
    required String descrizione,
  }) async {
    final id = await _db.rpc('template_doc_duplicate', params: {
      'p_source_template_id': sourceTemplateId,
      'p_codice': codice,
      'p_descrizione': descrizione,
    });
    return id as String;
  }

  Future<void> delete(String templateId) async {
    await _db.from('template_doc').delete().eq('id', templateId);
  }

  // ── GENERAZIONE PDF (per le pagine che usano i template) ──
  Future<Uint8List> buildPdfFromVersion({
    required TemplateDocVersionModel version,
    required Map<String, String> values,
    String? signerLabel,
    Uint8List? signaturePng,
  }) async {
    final logos = <Uint8List>[];
    for (final p in version.logoPaths) {
      logos.add(await downloadLogo(p));
    }
    return TemplateDocPdfBuilder.build(
      testo: version.testo,
      logos: logos,
      values: values,
      signerLabel: signerLabel,
      signaturePng: signaturePng,
    );
  }
  /// Template attivi con una versione pubblicata, pronti per essere scelti.
  /// [tipo] opzionale: 'liberatoria' | 'privacy' | 'altro'.
  Future<List<TemplateDocModel>> listSelectable({String? tipo}) async {
    var q = _db
        .from('v_template_doc_list')
        .select()
        .eq('attivo', true)
        .not('versione_pubblicata', 'is', null);

    if (tipo != null) q = q.eq('tipo', tipo);

    final rows = await q.order('descrizione');
    return rows.map<TemplateDocModel>(TemplateDocModel.fromMap).toList();
  }

  /// Versione pubblicata di un template, cercato per id.
  Future<TemplateDocVersionModel?> getPublishedByTemplateId(String templateId) async {
    final row = await _db
        .from('template_doc_version')
        .select()
        .eq('template_id', templateId)
        .eq('stato', 'pubblicato')
        .maybeSingle();
    return row == null ? null : TemplateDocVersionModel.fromMap(row);
  }
  /// Esempio d'uso dalle altre pagine:
  ///   final pdf = await service.buildPdfByCode(
  ///     codice: 'LIBERATORIA_GARA',
  ///     values: TemplateDocPlaceholders.fromAthlete(cognome: ..., nome: ...),
  ///   );
  ///   // poi: storage.from('tuo-bucket').uploadBinary(...) e/o invio mail
  Future<Uint8List> buildPdfByCode({
    required String codice,
    required Map<String, String> values,
    String? signerLabel,
    Uint8List? signaturePng,
  }) async {
    final v = await getPublishedByCode(codice);
    if (v == null) throw Exception('TEMPLATE_NOT_PUBLISHED: $codice');
    return buildPdfFromVersion(
      version: v,
      values: values,
      signerLabel: signerLabel,
      signaturePng: signaturePng,
    );
  }
}