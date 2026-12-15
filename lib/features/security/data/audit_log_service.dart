import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/audit_log_model.dart';

/// Lettura di public.audit_log (RLS: permesso security.log.read).
class AuditLogService {
  AuditLogService({SupabaseClient? client})
    : _db = client ?? Supabase.instance.client;

  final SupabaseClient _db;

  static const int pageSize = 100;

  /// Righe dal giorno [from] al giorno [to] compresi (date locali), più
  /// recenti per prime; [offset] per il "carica altri".
  Future<List<AuditLogModel>> search({
    required DateTime from,
    required DateTime to,
    String? profileId,
    String? athleteId,
    String? competitionId,
    String? tableName,
    AuditOperation? operation,
    int? txId,
    int offset = 0,
    int limit = pageSize,
  }) async {
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day).add(const Duration(days: 1));

    var query = _db
        .from('audit_log')
        .select()
        .gte('ts', start.toUtc().toIso8601String())
        .lt('ts', end.toUtc().toIso8601String());
    if (profileId != null) query = query.eq('profile_id', profileId);
    if (athleteId != null) query = query.eq('atleta_id', athleteId);
    if (competitionId != null) query = query.eq('competition_id', competitionId);
    if (tableName != null) query = query.eq('table_name', tableName);
    if (operation != null) query = query.eq('operation', operation.dbValue);
    if (txId != null) query = query.eq('tx_id', txId);

    final rows = await query
        .order('ts', ascending: false)
        .order('id', ascending: false)
        .range(offset, offset + limit - 1);
    return rows.map(AuditLogModel.fromMap).toList();
  }

  /// Righe massime dell'export Excel.
  static const int exportMaxRows = 20000;

  /// Tutte le righe della ricerca (per l'export), a blocchi di 1000, fino a
  /// [exportMaxRows] + 1: una riga in più indica che il limite è superato.
  Future<List<AuditLogModel>> searchAll({
    required DateTime from,
    required DateTime to,
    String? profileId,
    String? athleteId,
    String? competitionId,
    String? tableName,
    AuditOperation? operation,
    int? txId,
  }) async {
    const chunk = 1000;
    final all = <AuditLogModel>[];
    while (all.length <= exportMaxRows) {
      final rows = await search(
        from: from,
        to: to,
        profileId: profileId,
        athleteId: athleteId,
        competitionId: competitionId,
        tableName: tableName,
        operation: operation,
        txId: txId,
        offset: all.length,
        limit: chunk,
      );
      all.addAll(rows);
      if (rows.length < chunk) break;
    }
    return all.length > exportMaxRows + 1
        ? all.sublist(0, exportMaxRows + 1)
        : all;
  }

  /// Tabelle con il trigger di log attivo.
  Future<List<String>> getTrackedTables() async {
    final rows = await _db.rpc('audit_log_tables') as List;
    return rows.map((row) => row is Map ? row.values.first.toString() : row.toString()).toList();
  }

  Future<List<AuditLookup>> getUsers() async {
    final rows = await _db
        .from('profiles')
        .select('id, cognome, nome, email')
        .order('cognome')
        .order('nome');
    return rows
        .map(
          (r) => AuditLookup(
            id: r['id'] as String,
            label: _fullName(r['cognome'], r['nome']),
            detail: r['email'] as String?,
          ),
        )
        .toList();
  }

  /// Atleti: profili (gli atleti sono utenti con il ruolo athlete). Il log
  /// li collega in audit_log.atleta_id.
  Future<List<AuditLookup>> getMembers() async {
    final rows = await _db
        .from('profiles')
        .select('id, cognome, nome, email')
        .order('cognome')
        .order('nome');
    return rows
        .map(
          (r) => AuditLookup(
            id: r['id'] as String,
            label: _fullName(r['cognome'], r['nome']),
            detail: r['email'] as String?,
          ),
        )
        .toList();
  }

  /// Gare (audit_log.competition_id).
  Future<List<AuditLookup>> getItems() async {
    final rows = await _db
        .from('competitions')
        .select('id, descrizione, dt_gara')
        .order('dt_gara', ascending: false);
    return rows
        .map(
          (r) => AuditLookup(
            id: r['id'] as String,
            label: (r['descrizione'] as String?)?.trim() ?? '',
            detail: r['dt_gara']?.toString(),
          ),
        )
        .toList();
  }

  static String _fullName(Object? cognome, Object? nome) =>
      [cognome, nome]
          .where((v) => v != null && v.toString().trim().isNotEmpty)
          .join(' ');
}
