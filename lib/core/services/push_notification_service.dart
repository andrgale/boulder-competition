import 'dart:async';

import 'package:boulder_competition/core/routing/app_router.dart';
import 'package:boulder_competition/core/services/firebase_web_config.dart';
import 'package:boulder_competition/core/services/local_notification_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) await Firebase.initializeApp();
}

class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  final _foregroundMessagesController =
      StreamController<RemoteMessage>.broadcast();

  FirebaseMessaging? _messaging;
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  bool _started = false;

  /// true dal logout fino al login successivo: blocca il salvataggio di
  /// token nuovi (es. onTokenRefresh dopo deleteToken) per l'utente uscito.
  bool _suspended = false;

  Stream<RemoteMessage> get foregroundMessages =>
      _foregroundMessagesController.stream;

  Future<void> start() async {
    if (_started || !_supportsPushPlatform) return;

    final messaging = FirebaseMessaging.instance;
    _messaging = messaging;

    // Canale Android ad alta importanza per le notifiche in background
    // (banner a comparsa). Un errore qui non deve bloccare le push.
    try {
      await LocalNotificationService.instance.init(
        onTap: (_) => WidgetsBinding.instance.addPostFrameCallback((_) {
          appRouter.go('/athlete-home');
        }),
      );
    } catch (error) {
      debugPrint('Inizializzazione notifiche locali non riuscita: $error');
    }
    // Sul web le notifiche in background le gestisce il service worker
    // (web/firebase-messaging-sw.js).
    if (!kIsWeb) {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    }
    _foregroundSubscription = FirebaseMessaging.onMessage.listen(
      _foregroundMessagesController.add,
    );
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      _handleNotificationOpened,
    );

    // Sul web il permesso si chiede solo dopo un tocco dell'utente
    // (Safari e Firefox rifiutano la richiesta automatica): vedi
    // needsWebPermission / enableWebNotifications.
    if (!kIsWeb) {
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
    }

    if (_isNativeIOS) {
      await messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: false,
        sound: false,
      );
    }

    _tokenSubscription = messaging.onTokenRefresh.listen(
      (token) => unawaited(_saveTokenSafely(token)),
    );
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (state) {
        if (state.event == AuthChangeEvent.signedIn) _suspended = false;
        if (state.event == AuthChangeEvent.signedIn ||
            state.event == AuthChangeEvent.initialSession) {
          unawaited(_registerCurrentDeviceSafely());
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Errore durante il rinnovo della sessione Supabase: $error');
      },
    );
    _started = true;

    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) _handleNotificationOpened(initialMessage);
    await _registerCurrentDeviceSafely();
  }

  Future<void> _registerCurrentDeviceSafely() async {
    try {
      await registerCurrentDevice();
    } catch (error) {
      debugPrint('Registrazione dispositivo push non riuscita: $error');
    }
  }

  /// Web: true se il browser non ha ancora chiesto il permesso per le
  /// notifiche. In quel caso l'app mostra un invito con un pulsante.
  Future<bool> needsWebPermission() async {
    final messaging = _messaging;
    if (!kIsWeb || messaging == null) return false;
    try {
      final settings = await messaging.getNotificationSettings();
      return settings.authorizationStatus == AuthorizationStatus.notDetermined;
    } catch (error) {
      debugPrint('Lettura permesso notifiche non riuscita: $error');
      return false;
    }
  }

  /// Web: chiede il permesso (va chiamato dal tocco di un pulsante) e, se
  /// concesso, registra il browser. Restituisce true se il permesso è attivo.
  Future<bool> enableWebNotifications() async {
    final messaging = _messaging;
    if (!kIsWeb || messaging == null) return false;
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    final granted =
        settings.authorizationStatus == AuthorizationStatus.authorized;
    if (granted) await _registerCurrentDeviceSafely();
    return granted;
  }

  Future<void> registerCurrentDevice() async {
    final messaging = _messaging;
    if (!_supportsPushPlatform || messaging == null || _suspended) return;
    if (Supabase.instance.client.auth.currentUser == null) return;

    if (kIsWeb) {
      // Senza permesso getToken() aprirebbe la richiesta del browser:
      // qui si registra solo se l'utente ha già accettato.
      final settings = await messaging.getNotificationSettings();
      if (settings.authorizationStatus != AuthorizationStatus.authorized) {
        return;
      }
    } else if (_isNativeIOS && await messaging.getAPNSToken() == null) {
      return;
    }
    final token = await messaging.getToken(
      vapidKey: kIsWeb ? FirebaseWebConfig.vapidKey : null,
    );
    if (token == null || token.isEmpty) return;
    await _saveToken(token);
  }

  Future<void> _saveTokenSafely(String token) async {
    try {
      await _saveToken(token);
    } catch (error) {
      debugPrint('Registrazione token push non riuscita: $error');
    }
  }

  Future<void> _saveToken(String token) async {
    if (_suspended) return;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await Supabase.instance.client.from('user_devices').upsert({
      'auth_user_id': user.id,
      'fcm_token': token,
      'platform': kIsWeb
          ? 'web'
          : defaultTargetPlatform == TargetPlatform.iOS
          ? 'ios'
          : 'android',
      'language_code': _languageCode,
      'last_seen_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'fcm_token');
  }

  /// Scollega questo dispositivo dalle notifiche dell'utente corrente.
  ///
  /// Va chiamato PRIMA di `auth.signOut()`: la cancellazione da
  /// `user_devices` richiede la sessione (policy RLS sull'utente).
  /// Non lancia eccezioni e non blocca il logout per più di qualche secondo.
  Future<void> unregisterCurrentDevice() async {
    final messaging = _messaging;
    if (!_supportsPushPlatform || messaging == null) return;
    _suspended = true;
    try {
      await _unregister(messaging).timeout(const Duration(seconds: 5));
    } catch (error) {
      debugPrint('Rimozione dispositivo push non riuscita: $error');
    }
  }

  Future<void> _unregister(FirebaseMessaging messaging) async {
    // Sul simulatore iOS (o senza APNs) non esiste un token FCM: niente da fare.
    if (_isNativeIOS && await messaging.getAPNSToken() == null) {
      return;
    }
    if (kIsWeb) {
      // Senza permesso non c'è nessun token da rimuovere (e getToken()
      // aprirebbe la richiesta del browser durante il logout).
      final settings = await messaging.getNotificationSettings();
      if (settings.authorizationStatus != AuthorizationStatus.authorized) {
        return;
      }
    }
    final token = await messaging.getToken(
      vapidKey: kIsWeb ? FirebaseWebConfig.vapidKey : null,
    );
    if (token != null &&
        token.isNotEmpty &&
        Supabase.instance.client.auth.currentUser != null) {
      await Supabase.instance.client
          .from('user_devices')
          .delete()
          .eq('fcm_token', token);
    }
    // Invalida il token: anche se la riga non fosse stata cancellata,
    // FCM non consegnerà più notifiche a questo token.
    await messaging.deleteToken();
  }

  /// Tocco sulla notifica: apre la home dell'app atleta.
  void _handleNotificationOpened(RemoteMessage message) {
    openFromNotificationData(message.data);
  }

  /// Usato anche dal banner delle notifiche ricevute con l'app aperta.
  void openFromNotificationData(Map<String, dynamic> data) {
    const route = '/athlete-home';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      appRouter.go(route);
    });
  }

  Future<void> dispose() async {
    await _tokenSubscription?.cancel();
    await _authSubscription?.cancel();
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    _tokenSubscription = null;
    _authSubscription = null;
    _foregroundSubscription = null;
    _openedSubscription = null;
    _messaging = null;
    _started = false;
    _suspended = false;
  }

  String get _languageCode =>
      WidgetsBinding.instance.platformDispatcher.locale.languageCode
              .toLowerCase() ==
          'it'
      ? 'IT'
      : 'EN';

  /// Sul web aperto da iPhone defaultTargetPlatform vale iOS: le parti
  /// specifiche di APNs valgono solo per l'app nativa.
  bool get _isNativeIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  bool get _supportsPushPlatform => kIsWeb
      ? FirebaseWebConfig.isConfigured
      : (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
}
