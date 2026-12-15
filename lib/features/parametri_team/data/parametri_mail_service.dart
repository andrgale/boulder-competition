import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/parametri_mail_model.dart';

/// Il template mail è già configurato per la stessa funzionalità
/// (vincolo univoco pagina_function + template_mail_id).
class ParametriMailDuplicateException implements Exception {
  const ParametriMailDuplicateException();
}

class ParametriMailService {
  ParametriMailService({SupabaseClient? client})
      : _supabase = client ?? Supabase.instance.client;

  final SupabaseClient _supabase;
  static const String _table = 'parametri_mail';
  static const String _columns =
      'id, pagina_function, template_mail_id, send_mail, ordine, attivo, '
      'note, created_at, updated_at, '
      'email_templates(template_code, language, version, status, description)';

  // ── LETTURA ────────────────────────────────────────────
  Future<List<ParametriMailModel>> getParametriMail() async {
    final rows = await _supabase
        .from(_table)
        .select(_columns)
        .order('pagina_function')
        .order('ordine')
        .order('created_at');
    return rows.map(ParametriMailModel.fromMap).toList();
  }

  Future<ParametriMailModel?> getParametriMailById(String id) async {
    final row = await _supabase
        .from(_table)
        .select(_columns)
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : ParametriMailModel.fromMap(row);
  }

  /// Mail da inviare per una funzionalità (attive e con send_mail = true),
  /// nell'ordine di invio. È il metodo da usare nelle pagine che inviano mail.
  Future<List<ParametriMailModel>> getMailsToSend(String paginaFunction) async {
    final rows = await _supabase
        .from(_table)
        .select(_columns)
        .eq('pagina_function', paginaFunction)
        .eq('attivo', true)
        .eq('send_mail', true)
        .order('ordine')
        .order('created_at');
    return rows.map(ParametriMailModel.fromMap).toList();
  }

  /// Solo i codici dei template da inviare (funzione SQL
  /// `parametri_mail_codes`, utilizzabile anche dalle pagine dei soci).
  /// L'invio avviene per codice: send-template-email usa la versione attiva.
  Future<List<String>> getTemplateCodesToSend(String paginaFunction) async {
    final rows = await _supabase.rpc(
      'parametri_mail_codes',
      params: {'p_pagina_function': paginaFunction},
    );
    return [
      for (final row in rows as List)
        if ((row as Map)['template_code'] is String)
          (row['template_code'] as String).trim(),
    ].where((code) => code.isNotEmpty).toList();
  }

  // ── SCRITTURA ──────────────────────────────────────────
  Future<ParametriMailModel> insertParametriMail(ParametriMailModel value) =>
      _write(() => _supabase
          .from(_table)
          .insert(value.toWriteMap())
          .select(_columns)
          .single());

  Future<ParametriMailModel> updateParametriMail(ParametriMailModel value) =>
      _write(() => _supabase
          .from(_table)
          .update(value.toWriteMap())
          .eq('id', value.id)
          .select(_columns)
          .single());

  Future<void> deleteParametriMail(String id) async {
    await _supabase.from(_table).delete().eq('id', id);
  }

  Future<ParametriMailModel> _write(
    Future<Map<String, dynamic>> Function() action,
  ) async {
    try {
      return ParametriMailModel.fromMap(await action());
    } on PostgrestException catch (error) {
      if (error.code == '23505') throw const ParametriMailDuplicateException();
      rethrow;
    }
  }
}
