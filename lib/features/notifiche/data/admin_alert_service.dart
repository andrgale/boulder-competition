import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Argomento della segnalazione (admin_notifiche.tipo).
enum AdminAlertType {
  /// Nuovo atleta registrato dall'app (edge function create-athlete-user).
  newAthlete('atleta'),

  /// Iscrizione (o cancellazione dell'iscrizione) a una gara fatta
  /// dall'atleta dall'app.
  competitionRegistration('iscrizione');

  const AdminAlertType(this.dbValue);
  final String dbValue;

  static AdminAlertType? fromDb(String? value) {
    for (final t in values) {
      if (t.dbValue == value) return t;
    }
    return null;
  }
}

/// Operazione fatta dall'atleta (admin_notifiche.azione).
enum AdminAlertAction {
  insert('insert'),
  update('update'),
  delete('delete');

  const AdminAlertAction(this.dbValue);
  final String dbValue;

  static AdminAlertAction fromDb(String? value) {
    for (final a in values) {
      if (a.dbValue == value) return a;
    }
    return AdminAlertAction.update;
  }
}

/// Segnalazione non ancora cliccata dall'amministratore collegato.
class AdminAlert {
  const AdminAlert({
    required this.id,
    required this.createdAt,
    required this.type,
    required this.action,
    required this.profileId,
    required this.recordId,
    required this.details,
    required this.cognome,
    required this.nome,
  });

  final String id;
  final DateTime createdAt;
  final AdminAlertType? type;
  final AdminAlertAction action;
  /// Atleta (profiles.id) a cui si riferisce la segnalazione.
  final String? profileId;
  final String? recordId;
  final Map<String, dynamic> details;
  final String cognome;
  final String nome;

  String get athleteName => '$cognome $nome'.trim();

  String? detail(String key) {
    final value = details[key];
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  DateTime? detailDate(String key) => DateTime.tryParse(detail(key) ?? '');

  List<String> detailList(String key) {
    final value = details[key];
    if (value is List) return value.map((e) => e.toString()).toList();
    return const [];
  }

  factory AdminAlert.fromMap(Map<String, dynamic> map) => AdminAlert(
    id: map['id'] as String,
    createdAt:
        DateTime.tryParse(map['created_at'] as String? ?? '')?.toLocal() ??
        DateTime.now(),
    type: AdminAlertType.fromDb(map['tipo'] as String?),
    action: AdminAlertAction.fromDb(map['azione'] as String?),
    profileId: map['profile_id'] as String?,
    recordId: map['record_id'] as String?,
    details: (map['dettagli'] as Map?)?.cast<String, dynamic>() ?? const {},
    cognome: map['cognome'] as String? ?? '',
    nome: map['nome'] as String? ?? '',
  );
}

/// Segnalazioni agli amministratori (campanella del gestionale) delle
/// operazioni fatte dagli atleti dall'app.
///
/// [notifyFromAthleteApp] va chiamato SOLO dalle pagine athlete_* (app
/// atleti): le stesse operazioni fatte dal gestionale non devono generare
/// segnalazioni. L'atleta è sempre l'utente collegato.
class AdminAlertService {
  AdminAlertService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Registra la segnalazione. Non solleva mai eccezioni: un errore qui non
  /// deve far fallire il salvataggio dell'atleta, già riuscito.
  static Future<void> notifyFromAthleteApp({
    required AdminAlertType type,
    required AdminAlertAction action,
    String? recordId,
    Map<String, dynamic>? extra,
  }) async {
    try {
      await Supabase.instance.client
          .rpc(
            'notifica_admin_da_app',
            params: {
              'p_tipo': type.dbValue,
              'p_azione': action.dbValue,
              'p_record_id': recordId,
              'p_extra': extra ?? const <String, dynamic>{},
            },
          )
          .timeout(const Duration(seconds: 10));
    } catch (error) {
      debugPrint('Segnalazione amministratori non registrata: $error');
    }
  }

  Future<List<AdminAlert>> fetchUnread() async {
    final rows = await _client.rpc('admin_notifiche_da_leggere');
    return (rows as List)
        .map((r) => AdminAlert.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<void> markRead(String id) =>
      _client.rpc('segna_admin_notifica_letta', params: {'p_id': id});

  Future<void> markAllRead() =>
      _client.rpc('segna_tutte_admin_notifiche_lette');

  /// Avvisa a ogni nuova segnalazione (Supabase Realtime).
  RealtimeChannel subscribe(void Function() onInsert) {
    return _client
        .channel('admin-notifiche-${DateTime.now().microsecondsSinceEpoch}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'admin_notifiche',
          callback: (_) => onInsert(),
        )
        .subscribe();
  }

  Future<void> unsubscribe(RealtimeChannel channel) =>
      _client.removeChannel(channel);
}
