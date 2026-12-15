import 'dart:async';

import 'package:boulder_competition/core/services/email_service.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:boulder_competition/features/security/models/security_profile_model.dart';
//import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AthleteRegistrationService {
  AthleteRegistrationService(this._supabase, this._emailService);

  final SupabaseClient _supabase;
  final EmailService _emailService;
  //final supabase = Supabase.instance.client;

  // =====================================================
  // CHECK EMAIL ESISTENTE
  // =====================================================
  //
  Future<bool> emailExists(String email) async {
    final response = await _supabase.rpc(
      'check_email_exists',
      params: {'p_email': email},
    );

    return response as bool;
  }
  // =====================================================
  // REGISTRAZIONE ATLETA
  // =====================================================
  //
  // La funzione crea il profilo e assegna il ruolo atleta in modo server-side.

  Future<String?> registerAthlete({
    required String email,
    required String nome,
    required String cognome,
  }) async {
    final response = await _supabase.functions.invoke(
      'create-athlete-user',
      body: {
        'email': email,
        'nome': nome,
        'cognome': cognome,
        'issueRegistrationToken': true,
      },
    );

    final data = response.data as Map<String, dynamic>;

    final profileId = data['profile_id'] as String?;
    // Un token monouso per ogni template configurato in parametri_mail
    // (athlete_registration_page), emesso da create-athlete-user.
    final registrationTokens = [
      for (final item in (data['registration_tokens'] as List?) ?? const [])
        if (item is Map &&
            item['template_code'] is String &&
            item['token'] is String)
          (
            templateCode: item['template_code'] as String,
            token: item['token'] as String,
          ),
    ];
    final tempPassword = data['temp_password'] as String?;

    if (profileId == null) {
      throw StateError('create-athlete-user non ha restituito profile_id');
    }

    if (tempPassword == null || tempPassword.isEmpty) {
      throw StateError(
        'create-athlete-user non ha restituito temp_password',
      );
    }

    await updatePswFirstTime(
      profileId: profileId,
      pswFirstTime: tempPassword,
    );

    unawaited(() async {
      for (final item in registrationTokens) {
        try {
          // Variabili calcolate da send-template-email dal profilo appena
          // creato (catalogo email_variabili).
          await _emailService.sendTemplateEmail(
            email: email,
            toName: '$nome $cognome'.trim(),
            templateCode: item.templateCode,
            context: {'profile_id': profileId},
            registrationToken: item.token,
          );
        } catch (error) {
          debugPrint('Invio mail ${item.templateCode} non riuscito: $error');
        }
      }
    }());

    return profileId;
  }


  Future<SecurityProfileModel> updatePswFirstTime({
    required String profileId,
    required String? pswFirstTime,
  }) async {
    final row = await _supabase
        .from('profiles')
        .update({'psw_first_time': pswFirstTime})
        .eq('id', profileId)
        .select()
        .single();

    return SecurityProfileModel.fromMap(row);
  }

  // Future<void> sendTemplateEmail({
  //   required String email,
  //   required String toName,
  //   required String templateCode,
  //   required Map<String, dynamic> variables,
  //   String language = 'it',
  // }) async {
  //   try {
  //     await supabase.functions.invoke(
  //       'send-template-email',
  //       body: {
  //         'email': email,
  //         'toName': toName,
  //         'templateCode': templateCode,
  //         'language': language,
  //         'variables': variables,
  //       },
  //     );
  //   } catch (e) {
  //     // TODO: logging/retry lato server per l'invio mail.
  //     // Non rilanciare: la mail non deve bloccare il flusso chiamante.
  //   }
  // }

  // Map<String, String> buildEmailVariables(Map<String, String?> fields) {
  //   final result = <String, String>{};
  //   for (final entry in fields.entries) {
  //     final value = entry.value?.trim();
  //     if (value != null && value.isNotEmpty) {
  //       result[entry.key] = value;
  //     }
  //   }
  //   return result;
  // }
}
