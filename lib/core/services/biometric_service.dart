import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Sblocco dell'app con biometria (Face ID, Touch ID, impronta, volto).
///
/// La biometria NON sostituisce Supabase Auth: serve solo a sbloccare in
/// locale l'app bloccata per inattività ([AppLockController]), mentre la
/// sessione Supabase resta quella ottenuta con email e password.
///
/// Preferenze salvate sul dispositivo (SharedPreferences):
/// - `biometric.enabled`: id dell'utente che ha attivato lo sblocco;
/// - `biometric.offered.<userId>`: proposta dopo il login già mostrata.
/// Tutte le chiavi `biometric.*` vengono cancellate da [clearAll] al reset
/// della configurazione cliente.
class BiometricService {
  BiometricService._();

  static final BiometricService instance = BiometricService._();

  static const _prefix = 'biometric.';
  static const _enabledKey = '${_prefix}enabled';
  static String _offeredKey(String userId) => '${_prefix}offered.$userId';

  final LocalAuthentication _auth = LocalAuthentication();

  /// App native: telefono (Face ID, Touch ID, impronta, volto), Mac
  /// (Touch ID) e Windows (Windows Hello). Sul web local_auth non esiste.
  bool get isPlatformSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows);

  String? get _currentUserId =>
      Supabase.instance.client.auth.currentUser?.id;

  /// true se il dispositivo ha la biometria e almeno un dato registrato
  /// (volto o impronta). Se false la voce nel menu non viene mostrata.
  Future<bool> isAvailable() async {
    if (!isPlatformSupported) return false;
    try {
      if (!await _auth.isDeviceSupported()) return false;
      final types = await _auth.getAvailableBiometrics();
      return types.isNotEmpty;
    } catch (error) {
      debugPrint('Biometria non disponibile: $error');
      return false;
    }
  }

  /// Sblocco attivo per l'utente collegato e biometria ancora disponibile.
  Future<bool> isEnabledForCurrentUser() async {
    final userId = _currentUserId;
    if (userId == null || !isPlatformSupported) return false;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_enabledKey) != userId) return false;
    return isAvailable();
  }

  /// Mostra la richiesta del sistema (Face ID, impronta, Windows Hello...).
  /// Se la biometria non riesce il sistema propone il PIN/codice del
  /// dispositivo (o la password del Mac).
  /// Restituisce false se l'utente annulla o la verifica fallisce.
  Future<bool> authenticate(String reason) async {
    if (!isPlatformSupported) return false;
    try {
      return await _auth.authenticate(localizedReason: reason);
    } on LocalAuthException catch (error) {
      debugPrint('Autenticazione biometrica: ${error.code}');
      return false;
    } catch (error) {
      debugPrint('Autenticazione biometrica non riuscita: $error');
      return false;
    }
  }

  /// Attiva lo sblocco per l'utente collegato dopo una verifica riuscita.
  /// Restituisce false se la verifica non va a buon fine.
  Future<bool> enable(String reason) async {
    final userId = _currentUserId;
    if (userId == null) return false;
    if (!await authenticate(reason)) return false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_enabledKey, userId);
    await prefs.setBool(_offeredKey(userId), true);
    return true;
  }

  /// Disattiva lo sblocco (menu Account, logout).
  Future<void> disable() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_enabledKey);
  }

  /// La proposta dopo il login va mostrata una sola volta per utente.
  Future<bool> shouldOffer() async {
    final userId = _currentUserId;
    if (userId == null) return false;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_offeredKey(userId)) ?? false) return false;
    if (prefs.getString(_enabledKey) == userId) return false;
    return isAvailable();
  }

  Future<void> markOffered() async {
    final userId = _currentUserId;
    if (userId == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_offeredKey(userId), true);
  }

  /// Reset configurazione cliente: cancella flag e proposte già mostrate.
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where((k) => k.startsWith(_prefix))) {
      await prefs.remove(key);
    }
  }
}
