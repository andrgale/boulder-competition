import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/parametri_doc_model.dart';

/// Il template è già configurato per la stessa funzionalità
/// (vincolo univoco pagina_function + template_doc_id).
class ParametriDocDuplicateException implements Exception {
  const ParametriDocDuplicateException();
}

class ParametriDocService {
  ParametriDocService({SupabaseClient? client})
      : _supabase = client ?? Supabase.instance.client;

  final SupabaseClient _supabase;
  static const String _table = 'parametri_doc';
  static const String _columns =
      'id, pagina_function, template_doc_id, crea, allega_mail, upload, '
      'ordine, attivo, note, created_at, updated_at, '
      'template_doc(codice, descrizione, attivo)';

  // ── LETTURA ────────────────────────────────────────────
  Future<List<ParametriDocModel>> getParametriDoc() async {
    final rows = await _supabase
        .from(_table)
        .select(_columns)
        .order('pagina_function')
        .order('ordine')
        .order('created_at');
    return rows.map(ParametriDocModel.fromMap).toList();
  }

  Future<ParametriDocModel?> getParametriDocById(String id) async {
    final row = await _supabase
        .from(_table)
        .select(_columns)
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : ParametriDocModel.fromMap(row);
  }

  /// Righe attive di una funzionalità, nell'ordine di generazione.
  /// È il metodo da usare nelle pagine che producono documenti.
  Future<List<ParametriDocModel>> getActiveByFunction(
    String paginaFunction,
  ) async {
    final rows = await _supabase
        .from(_table)
        .select(_columns)
        .eq('pagina_function', paginaFunction)
        .eq('attivo', true)
        .order('ordine')
        .order('created_at');
    return rows.map(ParametriDocModel.fromMap).toList();
  }

  // ── SCRITTURA ──────────────────────────────────────────
  Future<ParametriDocModel> insertParametriDoc(ParametriDocModel value) =>
      _write(() => _supabase
          .from(_table)
          .insert(value.toWriteMap())
          .select(_columns)
          .single());

  Future<ParametriDocModel> updateParametriDoc(ParametriDocModel value) =>
      _write(() => _supabase
          .from(_table)
          .update(value.toWriteMap())
          .eq('id', value.id)
          .select(_columns)
          .single());

  Future<void> deleteParametriDoc(String id) async {
    await _supabase.from(_table).delete().eq('id', id);
  }

  Future<ParametriDocModel> _write(
    Future<Map<String, dynamic>> Function() action,
  ) async {
    try {
      return ParametriDocModel.fromMap(await action());
    } on PostgrestException catch (error) {
      if (error.code == '23505') throw const ParametriDocDuplicateException();
      rethrow;
    }
  }
}
