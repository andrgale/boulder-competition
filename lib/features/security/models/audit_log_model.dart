/// Riga di public.audit_log (log / trace delle operazioni sul database).
class AuditLogModel {
  final int id;
  final DateTime ts;
  final int txId;
  final String tableName;
  final AuditOperation operation;
  final String? recordId;
  final Map<String, dynamic>? oldData;
  final Map<String, dynamic>? newData;
  final List<String> changedFields;
  final String? profileId;
  final String? userEmail;
  final String? userName;
  final List<String> appRoles;
  final String dbRole;
  final String? jwtRole;
  final String source;
  final String? clientIp;
  final String? userAgent;
  final String? athleteId;
  final String? competitionId;

  const AuditLogModel({
    required this.id,
    required this.ts,
    required this.txId,
    required this.tableName,
    required this.operation,
    this.recordId,
    this.oldData,
    this.newData,
    this.changedFields = const [],
    this.profileId,
    this.userEmail,
    this.userName,
    this.appRoles = const [],
    required this.dbRole,
    this.jwtRole,
    required this.source,
    this.clientIp,
    this.userAgent,
    this.athleteId,
    this.competitionId,
  });

  factory AuditLogModel.fromMap(Map<String, dynamic> map) => AuditLogModel(
    id: (map['id'] as num).toInt(),
    ts: DateTime.parse(map['ts'] as String).toLocal(),
    txId: (map['tx_id'] as num).toInt(),
    tableName: map['table_name'] as String,
    operation: AuditOperation.fromDb(map['operation'] as String),
    recordId: map['record_id'] as String?,
    oldData: (map['old_data'] as Map?)?.cast<String, dynamic>(),
    newData: (map['new_data'] as Map?)?.cast<String, dynamic>(),
    changedFields: _strings(map['changed_fields']),
    profileId: map['profile_id'] as String?,
    userEmail: map['user_email'] as String?,
    userName: map['user_name'] as String?,
    appRoles: _strings(map['app_roles']),
    dbRole: map['db_role'] as String? ?? '',
    jwtRole: map['jwt_role'] as String?,
    source: map['source'] as String? ?? '',
    clientIp: map['client_ip'] as String?,
    userAgent: map['user_agent'] as String?,
    athleteId: map['atleta_id'] as String?,
    competitionId: map['competition_id'] as String?,
  );

  static List<String> _strings(Object? value) =>
      value is List ? value.map((e) => e.toString()).toList() : const [];

  /// Campi da mostrare nel dettaglio: in modifica solo quelli cambiati,
  /// altrimenti tutti quelli della riga inserita / cancellata.
  List<String> get detailFields {
    if (operation == AuditOperation.update) return changedFields;
    final data = newData ?? oldData ?? const {};
    return data.keys.toList()..sort();
  }
}

enum AuditOperation {
  insert('INSERT'),
  update('UPDATE'),
  delete('DELETE');

  const AuditOperation(this.dbValue);

  final String dbValue;

  static AuditOperation fromDb(String value) => AuditOperation.values
      .firstWhere((op) => op.dbValue == value, orElse: () => update);
}

/// Voce per i campi di ricerca (utente, socio, articolo).
class AuditLookup {
  final String id;
  final String label;
  final String? detail;

  const AuditLookup({required this.id, required this.label, this.detail});

  @override
  String toString() => label;
}
