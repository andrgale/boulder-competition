import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Stato di una richiesta di cancellazione (richieste_cancellazione.stato).
enum AccountDeletionStatus {
  open('aperta'),
  done('evasa');

  const AccountDeletionStatus(this.dbValue);
  final String dbValue;

  static AccountDeletionStatus fromDb(String? value) =>
      value == done.dbValue ? done : open;
}

/// Richiesta di cancellazione dell'account inviata da un atleta dall'app.
class AccountDeletionRequest {
  const AccountDeletionRequest({
    required this.id,
    required this.createdAt,
    required this.status,
    this.profileId,
    this.email,
    this.cognome,
    this.nome,
    this.motivo,
    this.evasaAt,
    this.noteAdmin,
  });

  final String id;
  final DateTime createdAt;
  final AccountDeletionStatus status;
  final String? profileId;
  final String? email;
  final String? cognome;
  final String? nome;
  final String? motivo;
  final DateTime? evasaAt;
  final String? noteAdmin;

  bool get isOpen => status == AccountDeletionStatus.open;

  String get fullName => '${cognome ?? ''} ${nome ?? ''}'.trim();

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.tryParse(value)?.toLocal() : null;

  factory AccountDeletionRequest.fromMap(Map<String, dynamic> map) =>
      AccountDeletionRequest(
        id: map['id'] as String,
        createdAt: _date(map['created_at']) ?? DateTime.now(),
        status: AccountDeletionStatus.fromDb(map['stato'] as String?),
        profileId: map['profile_id'] as String?,
        email: map['email'] as String?,
        cognome: map['cognome'] as String?,
        nome: map['nome'] as String?,
        motivo: map['motivo'] as String?,
        evasaAt: _date(map['evasa_at']),
        noteAdmin: map['note_admin'] as String?,
      );
}

/// Richieste di cancellazione dell'account (tabella richieste_cancellazione).
class AccountDeletionService {
  AccountDeletionService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const _table = 'richieste_cancellazione';

  /// Avviso interno all'app: chi modifica una richiesta (es. "Segna come
  /// evasa") lo incrementa, così la campanella si aggiorna subito senza
  /// dipendere dal realtime.
  static final ValueNotifier<int> changes = ValueNotifier(0);

  static void notifyChanged() => changes.value++;

  // ── app del socio ─────────────────────────────────────────────────────────

  /// Verifica la password dell'utente collegato (nuovo accesso con le stesse
  /// credenziali). Restituisce false se la password è sbagliata.
  Future<bool> verifyPassword(String password) async {
    final email = _client.auth.currentUser?.email;
    if (email == null || email.isEmpty) return false;
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
      return true;
    } on AuthException {
      return false;
    }
  }

  /// Crea la richiesta (o restituisce quella già aperta). Va chiamato prima
  /// del logout: la funzione usa l'utente collegato.
  Future<String> requestDeletion({String? reason}) async {
    final id = await _client.rpc(
      'richiedi_cancellazione_account',
      params: {'p_motivo': reason},
    );
    return id as String;
  }

  // ── gestionale ────────────────────────────────────────────────────────────

  Future<List<AccountDeletionRequest>> fetch({bool onlyOpen = false}) async {
    var query = _client.from(_table).select();
    if (onlyOpen) query = query.eq('stato', AccountDeletionStatus.open.dbValue);
    final rows = await query.order('created_at', ascending: false).limit(500);
    return (rows as List)
        .map(
          (r) => AccountDeletionRequest.fromMap(
            Map<String, dynamic>.from(r as Map),
          ),
        )
        .toList();
  }

  Future<List<AccountDeletionRequest>> fetchOpen() => fetch(onlyOpen: true);

  Future<void> markDone(String id, {String? note}) async {
    await _client.rpc(
      'evadi_richiesta_cancellazione',
      params: {'p_id': id, 'p_note': note},
    );
    notifyChanged();
  }

  /// Avvisa a ogni nuova richiesta o cambio di stato (Supabase Realtime).
  RealtimeChannel subscribe(void Function() onChange) {
    return _client
        .channel('richieste-canc-${DateTime.now().microsecondsSinceEpoch}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: _table,
          callback: (_) => onChange(),
        )
        .subscribe();
  }

  Future<void> unsubscribe(RealtimeChannel channel) =>
      _client.removeChannel(channel);
}
