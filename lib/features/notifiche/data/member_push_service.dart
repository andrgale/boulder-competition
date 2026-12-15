import 'package:supabase_flutter/supabase_flutter.dart';

/// Atleta (profilo con ruolo athlete) selezionabile come destinatario di una
/// notifica.
class PushMemberCandidate {
  const PushMemberCandidate({
    required this.id,
    required this.cognome,
    required this.nome,
    this.dataNascita,
  });

  final String id;
  final String cognome;
  final String nome;
  final DateTime? dataNascita;

  String get displayName => '$cognome $nome'.trim();

  factory PushMemberCandidate.fromMap(Map<String, dynamic> map) =>
      PushMemberCandidate(
        id: map['id'] as String,
        cognome: map['cognome'] as String? ?? '',
        nome: map['nome'] as String? ?? '',
        dataNascita: DateTime.tryParse(map['data_nascita'] as String? ?? ''),
      );
}

/// Esito (o anteprima con dryRun) di un invio agli atleti selezionati.
class MemberPushResult {
  const MemberPushResult({
    required this.recipients,
    required this.devices,
    required this.sent,
    required this.unreachableProfileIds,
  });

  /// Atleti selezionati.
  final int recipients;

  /// Dispositivi registrati di quegli atleti.
  final int devices;

  /// Notifiche consegnate a FCM (0 nell'anteprima).
  final int sent;

  /// Atleti senza nessun dispositivo registrato: non riceveranno la notifica.
  final List<String> unreachableProfileIds;

  factory MemberPushResult.fromMap(Map data) => MemberPushResult(
    recipients: (data['recipients'] as num?)?.toInt() ?? 0,
    devices: (data['devices'] as num?)?.toInt() ?? 0,
    sent: (data['sent'] as num?)?.toInt() ?? 0,
    unreachableProfileIds: [
      for (final id in (data['unreachableProfileIds'] as List?) ?? const [])
        id.toString(),
    ],
  );
}

/// Gestionale, menu Notifiche: notifiche push libere agli atleti
/// selezionati, tramite la Edge Function send-push-notification (profileIds).
class MemberPushService {
  MemberPushService({SupabaseClient? client})
    : _supabase = client ?? Supabase.instance.client;

  final SupabaseClient _supabase;
  static const _function = 'send-push-notification';

  /// Lunghezza minima del testo italiano: deve coincidere con
  /// MIN_MEMBERS_TEXT_LENGTH della Edge Function.
  static const minTextLength = 10;

  /// Lunghezza massima dei testi: deve coincidere con MAX_TEXT_LENGTH.
  static const maxTextLength = 500;

  /// Atleti (profili con ruolo athlete) ordinati per cognome e nome: funzione
  /// SQL push_atleti_destinatari (security definer, permesso
  /// notifiche.atleti.write), perché per RLS i profili degli altri utenti non
  /// sono leggibili da tutti.
  Future<List<PushMemberCandidate>> getActiveMembers() async {
    final rows = List<Map<String, dynamic>>.from(
      await _supabase.rpc('push_atleti_destinatari') as List,
    );
    // Ordine rifatto anche lato app, senza distinzione tra maiuscole e
    // minuscole né spazi iniziali: non dipende dalla collation del database.
    String key(String value) => value.trim().toLowerCase();
    return rows.map(PushMemberCandidate.fromMap).toList()..sort((a, b) {
      final byCognome = key(a.cognome).compareTo(key(b.cognome));
      return byCognome != 0 ? byCognome : key(a.nome).compareTo(key(b.nome));
    });
  }

  /// Anteprima: destinatari, dispositivi e atleti non raggiungibili.
  Future<MemberPushResult> preview(List<String> profileIds) =>
      _invoke({'profileIds': profileIds, 'dryRun': true});

  /// Invia la notifica. [textEn] facoltativo: se vuoto i dispositivi non in
  /// italiano ricevono il testo italiano.
  Future<MemberPushResult> send({
    required List<String> profileIds,
    required String textIt,
    String? textEn,
  }) => _invoke({
    'profileIds': profileIds,
    'textIt': textIt.trim(),
    'textEn': textEn?.trim() ?? '',
  });

  Future<MemberPushResult> _invoke(Map<String, dynamic> body) async {
    final response = await _supabase.functions.invoke(_function, body: body);
    final data = response.data;
    if (response.status < 200 || response.status >= 300 || data is! Map) {
      throw StateError('HTTP ${response.status}: $data');
    }
    if (data['error'] != null) throw StateError(data['error'].toString());
    return MemberPushResult.fromMap(data);
  }
}
