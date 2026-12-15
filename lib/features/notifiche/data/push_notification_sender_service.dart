import 'package:supabase_flutter/supabase_flutter.dart';

/// Esito di un invio tramite la Edge Function send-push-notification.
class PushSendResult {
  /// Atleti (profili con ruolo athlete).
  final int recipients;

  /// Dispositivi registrati (user_devices) degli atleti.
  final int devices;

  /// Notifiche consegnate a FCM con successo.
  final int sent;

  const PushSendResult({
    required this.recipients,
    required this.devices,
    required this.sent,
  });

  factory PushSendResult.fromMap(Map data) => PushSendResult(
    recipients: (data['recipients'] as num?)?.toInt() ?? 0,
    devices: (data['devices'] as num?)?.toInt() ?? 0,
    sent: (data['sent'] as num?)?.toInt() ?? 0,
  );
}

/// Invio delle notifiche parametrizzate (tabella notifications) a tutti i
/// atleti, tramite la Edge Function send-push-notification.
/// La funzione sceglie il testo nella lingua del dispositivo
/// (user_devices.language_code) con fallback su notifications.notifica.
class PushNotificationSenderService {
  PushNotificationSenderService({SupabaseClient? client})
    : _supabase = client ?? Supabase.instance.client;

  final SupabaseClient _supabase;
  static const _function = 'send-push-notification';

  /// Numero di atleti a cui verrebbe inviata la notifica (nessun invio).
  /// Calcolato dalla Edge Function con service role, così il conteggio è
  /// corretto anche per gli utenti che non vedono tutti i profili per RLS.
  /// Con [competitionId] conta solo gli iscritti a quella gara.
  Future<PushSendResult> countRecipients({String? competitionId}) => _invoke({
    'notificationCode': '',
    'dryRun': true,
    'competitionId': ?competitionId,
  });

  /// Invia la notifica con il codice indicato (notifications.codice).
  /// Con [competitionId] la notifica riguarda una gara: i destinatari sono
  /// gli atleti iscritti a quella gara (null = tutti gli atleti).
  Future<PushSendResult> sendByCode(
    String notificationCode, {
    String? competitionId,
  }) => _invoke({
    'notificationCode': notificationCode,
    'competitionId': ?competitionId,
  });

  Future<PushSendResult> _invoke(Map<String, dynamic> body) async {
    final response = await _supabase.functions.invoke(_function, body: body);
    final data = response.data;
    if (response.status < 200 || response.status >= 300 || data is! Map) {
      throw StateError('HTTP ${response.status}: $data');
    }
    if (data['error'] != null) throw StateError(data['error'].toString());
    return PushSendResult.fromMap(data);
  }
}
