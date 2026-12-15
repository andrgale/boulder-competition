import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EmailService {
  EmailService(this._supabase);

  final SupabaseClient _supabase;

  /// [context]: id da cui send-template-email calcola le variabili del
  /// catalogo email_variabili (socio_id, profile_id, registration_id,
  /// order_id). [variables]: solo le variabili fornite dal chiamante
  /// (es. PASSWORD).
  Future<void> sendTemplateEmail({
    required String email,
    required String toName,
    required String templateCode,
    Map<String, dynamic> variables = const {},
    Map<String, String>? context,
    String language = 'it',
    String? registrationToken,
  }) async {
    final response = await _supabase.functions.invoke(
      'send-template-email',
      headers: registrationToken != null
          ? {'x-registration-token': registrationToken}
          : null,
      body: {
        'email': email,
        'toName': toName,
        'templateCode': templateCode,
        'language': language,
        'variables': buildEmailVariables(variables),
        if (context != null && context.isNotEmpty) 'context': context,
      },
    );

    final data = response.data;
    if (response.status < 200 || response.status >= 300) {
      throw StateError('Invio email fallito (HTTP ${response.status}): $data');
    }
    if (data is! Map || data['ok'] != true) {
      throw StateError('La funzione email non ha confermato l’invio: $data');
    }
    debugPrint('sendTemplateEmail status: ${response.status}');
  }

  Map<String, dynamic> buildEmailVariables(Map<String, dynamic> raw) => {
        for (final entry in raw.entries)
          if (entry.value != null) entry.key: entry.value,
      };
}
