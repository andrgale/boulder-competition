import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:boulder_competition/core/services/email_service.dart';
import 'package:boulder_competition/features/parametri_team/data/parametri_doc_functions.dart';
import 'package:boulder_competition/features/parametri_team/data/parametri_mail_service.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/profile_photo/profile_photo_ref.dart';
import '../models/security_profile_model.dart';

/// Creazione utenza: l'email è già presente in Authentication, quindi
/// create-athlete-user non genera una nuova password (temp_password = null).
class UserAlreadyExistsException implements Exception {
  const UserAlreadyExistsException(this.email);

  final String email;

  @override
  String toString() => 'Utente già inserito: $email';
}

class SecurityProfileService {
  SecurityProfileService(this._supabase, this._emailService);

  final SupabaseClient _supabase;
  final EmailService _emailService;
  static const String _photoBucket = 'foto-profilo';

  Future<List<SecurityProfileModel>> getProfiles() async {
    final response = await _supabase
        .from('profiles')
        .select()
        .order('cognome')
        .order('nome');

    return response
        .map<SecurityProfileModel>((row) => SecurityProfileModel.fromMap(row))
        .toList();
  }

  Future<SecurityProfileModel?> getProfileByAuthUserId(
    String authUserId,
  ) async {
    final row = await _supabase
        .from('profiles')
        .select()
        .eq('auth_user_id', authUserId)
        .maybeSingle();
    return row == null ? null : SecurityProfileModel.fromMap(row);
  }

  /// Carica una nuova foto (o sostituisce quella precedente) e salva il path
  /// nello stesso profilo. Il bucket deve consentire solo MIME immagine ammessi.
  /// [crop]: zona da mostrare negli avatar (la foto resta intera).
  Future<String> saveProfilePhoto({
    required String profileId,
    required Uint8List bytes,
    required String mimeType,
    PhotoCrop? crop,
  }) async {
    if (bytes.isEmpty) throw ArgumentError('Il file immagine è vuoto');
    final extension = switch (mimeType.toLowerCase()) {
      'image/jpeg' => 'jpg',
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => throw ArgumentError('Formato immagine non supportato: $mimeType'),
    };

    final profile = await _supabase
        .from('profiles')
        .select('path_photo')
        .eq('id', profileId)
        .maybeSingle();
    if (profile == null) throw StateError('Profilo non trovato');
    final oldPath = profile['path_photo'] as String?;

    final random = Random.secure();
    final randomPart = List.generate(
      8,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final path =
        '$profileId/${DateTime.now().microsecondsSinceEpoch}_'
        '$randomPart.$extension';

    await _supabase.storage
        .from(_photoBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mimeType, upsert: false),
        );

    try {
      await _supabase
          .from('profiles')
          .update({'path_photo': path, 'photo_crop': crop?.toJson()})
          .eq('id', profileId);
    } catch (_) {
      // Se il salvataggio del path fallisce, elimina l'oggetto appena caricato.
      try {
        await _supabase.storage.from(_photoBucket).remove([path]);
      } catch (_) {
        // Mantiene l'errore originale; l'oggetto residuo può essere ripulito.
      }
      rethrow;
    }

    if (oldPath != null && oldPath.isNotEmpty && oldPath != path) {
      try {
        await _supabase.storage.from(_photoBucket).remove([oldPath]);
      } catch (error) {
        throw StateError(
          'La nuova foto è stata salvata, ma non è stato possibile eliminare '
          'la precedente: $error',
        );
      }
    }
    return path;
  }

  /// Scollega la foto dal profilo e rimuove il file dal bucket.
  Future<void> deleteProfilePhoto(String profileId) async {
    final profile = await _supabase
        .from('profiles')
        .select('path_photo')
        .eq('id', profileId)
        .maybeSingle();
    if (profile == null) throw StateError('Profilo non trovato');
    final path = profile['path_photo'] as String?;
    if (path == null || path.isEmpty) return;

    await _supabase
        .from('profiles')
        .update({'path_photo': null, 'photo_crop': null})
        .eq('id', profileId);
    try {
      await _supabase.storage.from(_photoBucket).remove([path]);
    } catch (error) {
      throw StateError(
        'Il profilo è stato aggiornato, ma non è stato possibile eliminare '
        'il file Storage: $error',
      );
    }
  }

  /// Foto del profilo (path nel bucket foto-profilo e zona da mostrare negli
  /// avatar); null se il profilo non ha una foto. Si mostra con
  /// ProfilePhotoImage, che scarica il file con la sessione dell'utente:
  /// niente link firmati che scadono.
  Future<ProfilePhotoRef?> getProfilePhoto(String profileId) async {
    final profile = await _supabase
        .from('profiles')
        .select('path_photo, photo_crop')
        .eq('id', profileId)
        .maybeSingle();
    if (profile == null) return null;
    return ProfilePhotoRef.fromColumns(
      profile['path_photo'],
      profile['photo_crop'],
    );
  }

  Future<void> updatePasswordChanged({
    required String profileId,
    required bool passwordChanged,
  }) async {
    await _supabase
        .from('profiles')
        .update({'password_changed': passwordChanged})
        .eq('id', profileId);
  }

  /// Elimina l'utenza (auth, ruoli, profilo). Con [deleteAllData] cancella
  /// anche tutti i dati dell'atleta (iscrizioni, liberatorie) e i suoi file (foto, PDF):
  /// restituisce la risposta della funzione (deletedFiles, fileErrors, ...).
  Future<Map<String, dynamic>> deleteClubUser({
    required String profileId,
    bool deleteAllData = false,
  }) async {
    try {
      final response = await _supabase.functions.invoke(
        'delete-athlete-user',
        body: {'profileId': profileId, 'deleteAllData': deleteAllData},
      );
      final data = response.data;
      if (data is Map && data['success'] != true) {
        throw Exception(data['error'] ?? 'Eliminazione non riuscita');
      }
      return data is Map ? Map<String, dynamic>.from(data) : const {};
    } on FunctionException catch (error) {
      final message = error.details is Map
          ? error.details['error'] ?? error.toString()
          : error.toString();
      throw Exception(message);
    }
  }

  Future<bool> isLastAdmin(String profileId) async {
    final adminRole = await _supabase
        .from('roles')
        .select('id')
        .eq('code', 'admin')
        .single();
    final adminRoleId = adminRole['id'];

    final myRoles = await _supabase
        .from('user_roles')
        .select('role_id')
        .eq('profile_id', profileId);
    final isAdmin = myRoles.any((row) => row['role_id'] == adminRoleId);
    if (!isAdmin) return false;

    final allAdmins = await _supabase
        .from('user_roles')
        .select('profile_id')
        .eq('role_id', adminRoleId);
    return allAdmins.length <= 1;
  }

  Future<String?> registerClubUser({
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
        'issueRegistrationToken': false,
      },
    );

    final data = response.data as Map<String, dynamic>;
    final profileId = data['profile_id'] as String?;
    final tempPassword = data['temp_password'] as String?;

    if (profileId == null) {
      throw StateError('create-athlete-user non ha restituito profile_id');
    }

    // temp_password presente ma null: l'utente esisteva già.
    if (data.containsKey('temp_password') && tempPassword == null) {
      throw UserAlreadyExistsException(email);
    }

    if (tempPassword == null || tempPassword.isEmpty) {
      throw StateError('create-athlete-user non ha restituito temp_password');
    }

    await updatePswFirstTime(
      profileId: profileId,
      pswFirstTime: tempPassword,
    );

    // Mail configurate in parametri_mail (ParametriDocFunctions.profileFormNew).
    // Come prima, l'invio non blocca la creazione dell'utente.
    unawaited(
      _sendNewUserMails(
        profileId: profileId,
        email: email,
        nome: nome,
        cognome: cognome,
        tempPassword: tempPassword,
      ),
    );

    return profileId;
  }

  /// Variabili calcolate da send-template-email dal profilo (catalogo
  /// email_variabili); qui passa solo la password provvisoria.
  Future<void> _sendNewUserMails({
    required String profileId,
    required String email,
    required String nome,
    required String cognome,
    required String tempPassword,
  }) async {
    try {
      final mailCodes = await ParametriMailService(
        client: _supabase,
      ).getTemplateCodesToSend(ParametriDocFunctions.profileFormNew);
      if (mailCodes.isEmpty) return;
      for (final code in mailCodes) {
        await _emailService.sendTemplateEmail(
          email: email,
          toName: '$nome $cognome'.trim(),
          templateCode: code,
          context: {'profile_id': profileId},
          variables: {'PASSWORD': tempPassword},
        );
      }
    } catch (error) {
      debugPrint('Invio mail nuovo utente non riuscito: $error');
    }
  }

  Future<List<String>> getProfileRoleIds(String profileId) async {
    final rows = await _supabase
        .from('user_roles')
        .select('role_id')
        .eq('profile_id', profileId);
    return rows.map<String>((row) => row['role_id'] as String).toList();
  }

  Future<String> getCognomeNomeProfilo(String profileId) async {
    final result = await _supabase.rpc(
      'getCognomeNomeProfilo',
      params: {'profileId': profileId},
    );
    return result as String;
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

  Future<void> setProfileRoles({
    required String profileId,
    required List<String> roleIds,
  }) async {
    try {
      await _supabase.rpc(
        'set_profile_roles',
        params: {'p_profile_id': profileId, 'p_role_ids': roleIds},
      );
    } on PostgrestException catch (error) {
      throw Exception(error.message);
    }
  }
}
